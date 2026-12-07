import AVFoundation
import Foundation

/// Anything that can speak a phrase. Lets tests (and later, Switch Control scanning)
/// use a fake instead of real audio.
protocol Speaking: AnyObject {
    func speak(_ text: String)
    func stop()
}

/// On-device text-to-speech using `AVSpeechSynthesizer`. No network, no cloud voices.
final class SpeechService: NSObject, Speaking {
    static let preferredLanguage = "en-AU"
    /// Fallbacks if no Australian English voice is installed.
    static let fallbackLanguages = ["en-GB", "en-US"]

    private let synthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        #if os(iOS)
        // .playback so speech is still audible with the iPad's silent switch on.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        #endif
    }

    func speak(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
        let utterance = AVSpeechUtterance(string: trimmed)
        utterance.voice = Self.bestVoice(from: AVSpeechSynthesisVoice.speechVoices())
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    /// Picks the highest-quality installed voice, preferring en-AU, then the fallbacks,
    /// then the system default for the Australian locale.
    static func bestVoice(from voices: [AVSpeechSynthesisVoice]) -> AVSpeechSynthesisVoice? {
        for language in [preferredLanguage] + fallbackLanguages {
            let matches = voices
                .filter { $0.language == language }
                .sorted { $0.quality.rawValue > $1.quality.rawValue }
            if let best = matches.first { return best }
        }
        return AVSpeechSynthesisVoice(language: preferredLanguage)
    }
}
