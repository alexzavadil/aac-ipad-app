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
}

extension Speaking {
    /// Convenience for a single tapped word.
    func speak(_ text: String) { speak(text, kind: .word) }
}

// MARK: - Voice selection (pure, testable)

/// The facts about an installed voice that matter for choosing one.
struct VoiceCandidate: Equatable {
    let identifier: String
    let name: String
    /// BCP-47 style, e.g. "en-AU".
    let language: String
    /// Higher is better (default 1, enhanced 2, premium 3).
    let qualityRank: Int
}

enum VoiceSelector {
    static let preferredLanguage = "en-AU"
    /// Built-in Australian English voices to prefer if installed.
    static let preferredNames = ["Karen", "Lee"]

    /// Order of preference:
    /// 1. Karen or Lee (en-AU), if installed
    /// 2. any other installed en-AU voice (best quality first)
    /// 3. any other English voice (best quality first)
    /// Returns nil if no English voice is installed (the caller then lets the system pick a default).
    static func choose(from voices: [VoiceCandidate]) -> VoiceCandidate? {
        let australian = voices.filter { normalised($0.language) == preferredLanguage }
        for name in preferredNames {
            if let match = best(of: australian.filter { $0.name.hasPrefix(name) }) { return match }
        }
        if let match = best(of: australian) { return match }
        return best(of: voices.filter { normalised($0.language).hasPrefix("en") })
    }

    private static func normalised(_ language: String) -> String {
        language.replacingOccurrences(of: "_", with: "-")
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
    /// for beginning communicators. Documented choice; a rate setting can come later.
    static let defaultRate: Float = 0.45

    private let output: UtteranceOutput
    private let installedVoices: () -> [VoiceCandidate]
    private let rate: Float
    /// The full-message utterance in progress, if any. Compared by identity so a late "cancelled"
    /// callback from a replaced utterance cannot clear the flag for the new one.
    private var currentMessage: AVSpeechUtterance?

    var isSpeakingMessage: Bool { currentMessage != nil }

    init(output: UtteranceOutput = SystemSynthesizer(),
         rate: Float = SpeechService.defaultRate,
         installedVoices: @escaping () -> [VoiceCandidate] = SpeechService.systemVoices) {
        self.output = output
        self.rate = rate
        self.installedVoices = installedVoices
        // .playback so speech is still audible with the iPad's silent switch on.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        output.onFinish = { [weak self] utterance in
            guard let self, self.currentMessage === utterance else { return }
            self.currentMessage = nil
        }
    }

    func speak(_ text: String, kind: SpeechKind) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // A tapped word never cuts off a message that is being spoken.
        if kind == .word && isSpeakingMessage { return }

        // Otherwise a new utterance replaces the previous one, so speech never piles up.
        output.stopImmediately()
        try? AVAudioSession.sharedInstance().setActive(true)

        let utterance = AVSpeechUtterance(string: Self.pronunciationText(for: trimmed))
        utterance.rate = rate
        if let chosen = VoiceSelector.choose(from: installedVoices()),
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
