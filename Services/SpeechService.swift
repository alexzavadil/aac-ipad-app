import AVFoundation
import Foundation

/// What an utterance is for. A tapped word is `.word`; the Speak control and the message bar are `.message`.
enum SpeechKind: Equatable {
    case word
    case message
}

/// Anything that can speak a phrase. Lets tests use a fake instead of real audio.
/// Used from the main thread only.
protocol Speaking: AnyObject {
    /// True from the moment a full message starts until it finishes or is stopped.
    var isSpeakingMessage: Bool { get }
    /// A `.word` utterance is ignored while a message is being spoken, so a stray tap can never cut it off.
    /// A `.message` utterance always replaces whatever is being spoken.
    func speak(_ text: String, kind: SpeechKind)
    func stop()
    /// Updates voice, rate and pitch from settings.
    func configure(voiceIdentifier: String?, rate: Float, pitch: Float)
    /// Speaks a short preview phrase using explicit voice/rate/pitch settings.
    func speakPreview(_ text: String, voiceIdentifier: String?, rate: Float, pitch: Float)
}

extension Speaking {
    /// Convenience for a single tapped word.
    func speak(_ text: String) { speak(text, kind: .word) }
    func configure(voiceIdentifier: String?, rate: Float, pitch: Float) {}
    func speakPreview(_ text: String, voiceIdentifier: String?, rate: Float, pitch: Float) {
        speak(text, kind: .word)
    }
}

// MARK: - Voice selection (pure, testable)

/// The facts about an installed voice that matter for choosing one.
struct VoiceCandidate: Equatable, Identifiable {
    let identifier: String
    let name: String
    /// BCP-47 style, e.g. "en-AU".
    let language: String
    /// Higher is better (default 1, enhanced 2, premium 3).
    let qualityRank: Int

    var id: String { identifier }

    var isAustralianEnglish: Bool {
        VoiceSelector.normalised(language) == VoiceSelector.preferredLanguage
    }

    var isEnglish: Bool {
        VoiceSelector.normalised(language).hasPrefix("en")
    }

    var qualityLabel: String? {
        switch qualityRank {
        case 3: return "Premium"
        case 2: return "Enhanced"
        default: return nil
        }
    }
}

enum VoiceSelector {
    static let preferredLanguage = "en-AU"
    /// Built-in Australian English voices to prefer if installed.
    static let preferredNames = ["Karen", "Lee"]

    /// Order of preference when no explicit voice identifier is chosen:
    /// 1. Karen or Lee (en-AU), if installed
    /// 2. any other installed en-AU voice (best quality first)
    /// 3. any other English voice (best quality first)
    /// Returns nil if no English voice is installed (the caller then lets the system pick a default).
    static func choose(from voices: [VoiceCandidate], preferredIdentifier: String? = nil) -> VoiceCandidate? {
        if let preferredIdentifier, !preferredIdentifier.isEmpty,
           let exact = voices.first(where: { $0.identifier == preferredIdentifier }) {
            return exact
        }
        let australian = voices.filter { normalised($0.language) == preferredLanguage }
        for name in preferredNames {
            if let match = best(of: australian.filter { $0.name.hasPrefix(name) }) { return match }
        }
        if let match = best(of: australian) { return match }
        return best(of: voices.filter { normalised($0.language).hasPrefix("en") })
    }

    /// Sorts installed English voices for the US-05 voice picker:
    /// Australian English first (Karen, Lee, highest quality, then name), then other English voices.
    static func sortedEnglishVoices(from voices: [VoiceCandidate]) -> [VoiceCandidate] {
        voices.filter(\.isEnglish).sorted { lhs, rhs in
            if lhs.isAustralianEnglish != rhs.isAustralianEnglish {
                return lhs.isAustralianEnglish
            }
            if lhs.isAustralianEnglish {
                let lhsPref = preferredNameRank(lhs.name)
                let rhsPref = preferredNameRank(rhs.name)
                if lhsPref != rhsPref { return lhsPref < rhsPref }
            }
            if lhs.qualityRank != rhs.qualityRank {
                return lhs.qualityRank > rhs.qualityRank
            }
            if lhs.name != rhs.name {
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
            return lhs.identifier < rhs.identifier
        }
    }

    static func normalised(_ language: String) -> String {
        language.replacingOccurrences(of: "_", with: "-")
    }

    private static func preferredNameRank(_ name: String) -> Int {
        for (idx, pref) in preferredNames.enumerated() where name.hasPrefix(pref) {
            return idx
        }
        return preferredNames.count
    }

    /// Highest quality first; ties broken by identifier so the result is deterministic.
    private static func best(of voices: [VoiceCandidate]) -> VoiceCandidate? {
        voices.sorted {
            if $0.qualityRank != $1.qualityRank { return $0.qualityRank > $1.qualityRank }
            return $0.identifier < $1.identifier
        }.first
    }
}

// MARK: - Output abstraction

/// The small part of `AVSpeechSynthesizer` we use, so tests can observe it.
protocol UtteranceOutput: AnyObject {
    /// Called on the main thread when an utterance finished or was cancelled.
    var onFinish: ((AVSpeechUtterance) -> Void)? { get set }
    func stopImmediately()
    func enqueue(_ utterance: AVSpeechUtterance)
}

/// The real output: an `AVSpeechSynthesizer` that reports when an utterance ends.
final class SystemSynthesizer: NSObject, UtteranceOutput, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    var onFinish: ((AVSpeechUtterance) -> Void)?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func stopImmediately() {
        _ = synthesizer.stopSpeaking(at: .immediate)
    }

    func enqueue(_ utterance: AVSpeechUtterance) {
        synthesizer.speak(utterance)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        notify(utterance)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        notify(utterance)
    }

    private func notify(_ utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { [weak self] in self?.onFinish?(utterance) }
    }
}

// MARK: - Speech service

/// On-device text-to-speech with `AVSpeechSynthesizer`. No network, no cloud voices.
final class SpeechService: Speaking {
    /// Default speaking rate. `AVSpeechUtterance` rates run from 0 (slowest) to 1 (fastest) and the system
    /// default (`AVSpeechUtteranceDefaultSpeechRate`) is 0.5, so 0.45 is 90% of the default: slightly slower,
    /// for beginning communicators.
    static let defaultRate: Float = 0.45
    /// Default pitch multiplier.
    static let defaultPitch: Float = 1.0

    private let output: UtteranceOutput
    private let installedVoices: () -> [VoiceCandidate]
    private var voiceIdentifier: String?
    private var rate: Float
    private var pitch: Float
    /// The full-message utterance in progress, if any. Compared by identity so a late "cancelled"
    /// callback from a replaced utterance cannot clear the flag for the new one.
    private var currentMessage: AVSpeechUtterance?

    var isSpeakingMessage: Bool { currentMessage != nil }

    init(output: UtteranceOutput = SystemSynthesizer(),
         voiceIdentifier: String? = nil,
         rate: Float = SpeechService.defaultRate,
         pitch: Float = SpeechService.defaultPitch,
         installedVoices: @escaping () -> [VoiceCandidate] = SpeechService.systemVoices) {
        self.output = output
        self.voiceIdentifier = voiceIdentifier
        self.rate = rate
        self.pitch = pitch
        self.installedVoices = installedVoices
        // .playback so speech is still audible with the iPad's silent switch on.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        output.onFinish = { [weak self] utterance in
            guard let self, self.currentMessage === utterance else { return }
            self.currentMessage = nil
        }
    }

    func configure(voiceIdentifier: String?, rate: Float, pitch: Float) {
        self.voiceIdentifier = voiceIdentifier
        self.rate = rate
        self.pitch = pitch
    }

    func speak(_ text: String, kind: SpeechKind) {
        enqueueUtterance(text, kind: kind, voiceIdentifier: voiceIdentifier, rate: rate, pitch: pitch)
    }

    func speakPreview(_ text: String, voiceIdentifier: String?, rate: Float, pitch: Float) {
        currentMessage = nil
        enqueueUtterance(text, kind: .word, voiceIdentifier: voiceIdentifier, rate: rate, pitch: pitch)
    }

    private func enqueueUtterance(_ text: String,
                                  kind: SpeechKind,
                                  voiceIdentifier: String?,
                                  rate: Float,
                                  pitch: Float) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // A tapped word never cuts off a message that is being spoken.
        if kind == .word && isSpeakingMessage { return }

        // Otherwise a new utterance replaces the previous one, so speech never piles up.
        output.stopImmediately()
        try? AVAudioSession.sharedInstance().setActive(true)

        let utterance = AVSpeechUtterance(string: Self.pronunciationText(for: trimmed))
        utterance.rate = rate
        utterance.pitchMultiplier = pitch
        if let chosen = VoiceSelector.choose(from: installedVoices(), preferredIdentifier: voiceIdentifier),
           let voice = AVSpeechSynthesisVoice(identifier: chosen.identifier) {
            utterance.voice = voice
        } else {
            // No English voice installed: ask for en-AU; if that is nil the system default voice
            // is used. Either way we still speak rather than failing silently.
            utterance.voice = AVSpeechSynthesisVoice(language: VoiceSelector.preferredLanguage)
        }
        currentMessage = (kind == .message) ? utterance : nil
        output.enqueue(utterance)
    }

    /// Text handed to `AVSpeechSynthesizer`.
    ///
    /// A lone capital "I" is read out as the letter name, "capital I". Lower-case "i" on its own is
    /// spoken as the word "I" (sounds like "eye"). Only a standalone "I" is changed; "I" inside a
    /// sentence is already spoken correctly and is left exactly as it is.
    static func pronunciationText(for text: String) -> String {
        text == "I" ? "i" : text
    }

    func stop() {
        currentMessage = nil
        output.stopImmediately()
    }

    static func systemVoices() -> [VoiceCandidate] {
        AVSpeechSynthesisVoice.speechVoices().map {
            VoiceCandidate(identifier: $0.identifier,
                           name: $0.name,
                           language: $0.language,
                           qualityRank: $0.quality.rawValue)
        }
    }
}
