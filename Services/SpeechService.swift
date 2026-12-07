import AVFoundation
import Foundation

/// Anything that can speak a phrase. Lets tests use a fake instead of real audio.
protocol Speaking: AnyObject {
    func speak(_ text: String)
    func stop()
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
    func stopImmediately()
    func enqueue(_ utterance: AVSpeechUtterance)
}

extension AVSpeechSynthesizer: UtteranceOutput {
    func stopImmediately() {
        _ = stopSpeaking(at: .immediate)
    }

    func enqueue(_ utterance: AVSpeechUtterance) {
        speak(utterance)
    }
}

// MARK: - Speech service

/// On-device text-to-speech with `AVSpeechSynthesizer`. No network, no cloud voices.
final class SpeechService: Speaking {
    private let output: UtteranceOutput
    private let installedVoices: () -> [VoiceCandidate]

    init(output: UtteranceOutput = AVSpeechSynthesizer(),
         installedVoices: @escaping () -> [VoiceCandidate] = SpeechService.systemVoices) {
        self.output = output
        self.installedVoices = installedVoices
        // .playback so speech is still audible with the iPad's silent switch on.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
    }

    func speak(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // A new utterance replaces the previous one, so speech never piles up.
        output.stopImmediately()
        try? AVAudioSession.sharedInstance().setActive(true)

        let utterance = AVSpeechUtterance(string: trimmed)
        if let chosen = VoiceSelector.choose(from: installedVoices()),
           let voice = AVSpeechSynthesisVoice(identifier: chosen.identifier) {
            utterance.voice = voice
        } else {
            // No English voice installed: ask for en-AU; if that is nil the system default voice
            // is used. Either way we still speak rather than failing silently.
            utterance.voice = AVSpeechSynthesisVoice(language: VoiceSelector.preferredLanguage)
        }
        output.enqueue(utterance)
    }

    func stop() {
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
