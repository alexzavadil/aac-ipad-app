import AVFoundation
@testable import SCTalk

/// Records what the board asked to be spoken.
final class FakeSpeaker: Speaking {
    private(set) var spoken: [String] = []
    private(set) var stopCount = 0
    func speak(_ text: String) { spoken.append(text) }
    func stop() { stopCount += 1 }
}

/// Stands in for AVSpeechSynthesizer so the order of stop/speak can be checked.
final class FakeOutput: UtteranceOutput {
    enum Event: Equatable {
        case stop
        case speak(String)
    }
    private(set) var events: [Event] = []
    private(set) var utterances: [AVSpeechUtterance] = []
    func stopImmediately() { events.append(.stop) }
    func enqueue(_ utterance: AVSpeechUtterance) {
        utterances.append(utterance)
        events.append(.speak(utterance.speechString))
    }
}
