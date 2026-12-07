import AVFoundation
import XCTest
@testable import SCTalk

/// US-02: speaking, voice choice, and one utterance at a time.
final class SpeechTests: XCTestCase {
    private func voice(_ id: String, _ name: String, _ language: String, quality: Int = 1) -> VoiceCandidate {
        VoiceCandidate(identifier: id, name: name, language: language, qualityRank: quality)
    }

    // Voice selection

    func testPrefersKarenOverOtherAustralianVoices() {
        let voices = [voice("a", "Catherine", "en-AU", quality: 3),
                      voice("b", "Karen", "en-AU", quality: 1),
                      voice("c", "Daniel", "en-GB", quality: 3)]
        XCTAssertEqual(VoiceSelector.choose(from: voices)?.identifier, "b")
    }

    func testPrefersLeeWhenKarenIsMissing() {
        let voices = [voice("a", "Catherine", "en-AU"), voice("b", "Lee", "en-AU"), voice("c", "Samantha", "en-US")]
        XCTAssertEqual(VoiceSelector.choose(from: voices)?.identifier, "b")
    }

    func testUsesBestInstalledAustralianVoiceWhenNeitherKarenNorLee() {
        let voices = [voice("a", "Catherine", "en-AU", quality: 1),
                      voice("b", "Gordon", "en-AU", quality: 2),
                      voice("c", "Samantha", "en-US", quality: 3)]
        XCTAssertEqual(VoiceSelector.choose(from: voices)?.identifier, "b")
    }

    func testAcceptsUnderscoreLanguageCodes() {
        XCTAssertEqual(VoiceSelector.choose(from: [voice("a", "Karen", "en_AU")])?.identifier, "a")
    }

    func testFallsBackToAnotherEnglishVoiceWhenNoAustralianVoice() {
        let voices = [voice("a", "Amelie", "fr-FR", quality: 3), voice("b", "Daniel", "en-GB"), voice("c", "Samantha", "en-US", quality: 2)]
        XCTAssertEqual(VoiceSelector.choose(from: voices)?.identifier, "c")
    }

    func testReturnsNilWhenNoEnglishVoiceInstalled() {
        XCTAssertNil(VoiceSelector.choose(from: [voice("a", "Amelie", "fr-FR")]))
        XCTAssertNil(VoiceSelector.choose(from: []))
    }

    func testSelectionIsDeterministicOnTies() {
        let voices = [voice("z", "Gordon", "en-AU"), voice("m", "Matilda", "en-AU")]
        XCTAssertEqual(VoiceSelector.choose(from: voices)?.identifier, "m")
    }

    // Speech service

    func testServiceStopsPreviousSpeechBeforeSpeakingANewWord() {
        let output = FakeOutput()
        let service = SpeechService(output: output, installedVoices: { [] })
        service.speak("want")
        service.speak("more")
        XCTAssertEqual(output.events, [.stop, .speak("want"), .stop, .speak("more")])
    }

    func testServiceStillSpeaksWithNoEnglishVoiceInstalled() {
        let output = FakeOutput()
        let service = SpeechService(output: output, installedVoices: { [] })
        service.speak("stop")
        XCTAssertEqual(output.utterances.count, 1)
    }

    func testServiceIgnoresEmptyText() {
        let output = FakeOutput()
        SpeechService(output: output, installedVoices: { [] }).speak("  \n ")
        XCTAssertTrue(output.events.isEmpty)
    }

    func testPreferredLanguageIsAustralianEnglish() {
        XCTAssertEqual(VoiceSelector.preferredLanguage, "en-AU")
    }
}
