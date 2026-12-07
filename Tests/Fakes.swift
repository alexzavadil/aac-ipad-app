import AVFoundation
@testable import SCTalk

/// Records what the board asked to be spoken.
final class FakeSpeaker: Speaking {
    private(set) var spoken: [String] = []
    private(set) var kinds: [SpeechKind] = []
    private(set) var stopCount = 0
    /// Tests set this to pretend a full message is being spoken.
    var isSpeakingMessage = false
    func speak(_ text: String, kind: SpeechKind) {
        spoken.append(text)
        kinds.append(kind)
    }
    func stop() {
        stopCount += 1
        isSpeakingMessage = false
    }
}

/// Stands in for AVSpeechSynthesizer so the order of stop/speak can be checked.
final class FakeOutput: UtteranceOutput {
    enum Event: Equatable {
        case stop
        case speak(String)
    }
    private(set) var events: [Event] = []
    private(set) var utterances: [AVSpeechUtterance] = []
    var onFinish: ((AVSpeechUtterance) -> Void)?
    /// Pretend the synthesizer reported that an utterance ended (finished or cancelled).
    func finish(_ utterance: AVSpeechUtterance) { onFinish?(utterance) }
    func stopImmediately() { events.append(.stop) }
    func enqueue(_ utterance: AVSpeechUtterance) {
        utterances.append(utterance)
        events.append(.speak(utterance.speechString))
    }
}
