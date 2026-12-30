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

    // Speaking rate

    func testDefaultRateIsSlightlySlowerThanTheSystemDefault() {
        XCTAssertEqual(SpeechService.defaultRate, 0.45)
        XCTAssertLessThan(SpeechService.defaultRate, AVSpeechUtteranceDefaultSpeechRate)
        XCTAssertGreaterThan(SpeechService.defaultRate, AVSpeechUtteranceMinimumSpeechRate)
    }

    func testEveryUtteranceUsesTheDefaultRate() {
        let output = FakeOutput()
        let service = SpeechService(output: output, installedVoices: { [] })
        service.speak("want")
        service.speak("I want more", kind: .message)
        XCTAssertEqual(output.utterances.map(\.rate), [SpeechService.defaultRate, SpeechService.defaultRate])
    }

    // A tap must not cut off a message being spoken

    func testWordTapIsIgnoredWhileAMessageIsBeingSpoken() {
        let output = FakeOutput()
        let service = SpeechService(output: output, installedVoices: { [] })
        service.speak("I want more", kind: .message)
        XCTAssertTrue(service.isSpeakingMessage)

        service.speak("stop", kind: .word)
        XCTAssertEqual(output.events, [.stop, .speak("I want more")], "the tap must not stop or replace the message")
        XCTAssertTrue(service.isSpeakingMessage)
    }

    func testWordsSpeakAgainOnceTheMessageHasFinished() {
        let output = FakeOutput()
        let service = SpeechService(output: output, installedVoices: { [] })
        service.speak("I want more", kind: .message)
        output.finish(output.utterances[0])
        XCTAssertFalse(service.isSpeakingMessage)

        service.speak("stop", kind: .word)
        XCTAssertEqual(output.events.last, .speak("stop"))
    }

    func testLateCancelCallbackFromAReplacedMessageDoesNotClearTheNewOne() {
        let output = FakeOutput()
        let service = SpeechService(output: output, installedVoices: { [] })
        service.speak("first message", kind: .message)
        service.speak("second message", kind: .message)
        output.finish(output.utterances[0]) // the system reports the replaced utterance as cancelled
        XCTAssertTrue(service.isSpeakingMessage)
        output.finish(output.utterances[1])
        XCTAssertFalse(service.isSpeakingMessage)
    }

    func testAMessageAlwaysReplacesSpeechInProgress() {
        let output = FakeOutput()
        let service = SpeechService(output: output, installedVoices: { [] })
        service.speak("want")
        service.speak("I want more", kind: .message)
        XCTAssertEqual(output.events, [.stop, .speak("want"), .stop, .speak("I want more")])
    }

    // A tapped "I" must not be spoken as "capital I"

    func testStandaloneCapitalIIsSpokenAsTheWordNotTheLetterName() {
        let output = FakeOutput()
        let service = SpeechService(output: output, installedVoices: { [] })
        service.speak("I", kind: .word)
        XCTAssertEqual(output.utterances.map(\.speechString), ["i"])
        XCTAssertEqual(SpeechService.pronunciationText(for: "I"), "i")
    }

    func testStandaloneIWithSurroundingWhitespaceIsAlsoNormalised() {
        let output = FakeOutput()
        let service = SpeechService(output: output, installedVoices: { [] })
        service.speak(" I \n", kind: .word)
        XCTAssertEqual(output.utterances.map(\.speechString), ["i"])
    }

    func testSentencesStartingWithIAreUnchanged() {
        let output = FakeOutput()
        let service = SpeechService(output: output, installedVoices: { [] })
        service.speak("I want more", kind: .message)
        output.finish(output.utterances[0])
        service.speak("I like", kind: .word)
        service.speak("want I", kind: .message)
        XCTAssertEqual(output.utterances.map(\.speechString), ["I want more", "I like", "want I"])
        XCTAssertEqual(SpeechService.pronunciationText(for: "it"), "it")
        XCTAssertEqual(SpeechService.pronunciationText(for: "In"), "In")
    }

    // US-05 & US-06: Preferred voice identifier, sorting, custom rate and pitch

    func testVoiceSelectorHonoursExplicitPreferredIdentifier() {
        let voices = [voice("karen", "Karen", "en-AU", quality: 2),
                      voice("lee", "Lee", "en-AU", quality: 2),
                      voice("dan", "Daniel", "en-GB", quality: 3)]
        XCTAssertEqual(VoiceSelector.choose(from: voices, preferredIdentifier: "dan")?.identifier, "dan")
        // Unknown identifier falls back cleanly to automatic en-AU preference.
        XCTAssertEqual(VoiceSelector.choose(from: voices, preferredIdentifier: "missing")?.identifier, "karen")
    }

    func testSortedEnglishVoicesPlacesAustralianEnglishAndKarenLeeFirst() {
        let voices = [voice("fr", "Amelie", "fr-FR", quality: 3),
                      voice("us", "Samantha", "en-US", quality: 3),
                      voice("au-cat", "Catherine", "en-AU", quality: 3),
                      voice("au-lee", "Lee", "en-AU", quality: 2),
                      voice("au-karen", "Karen", "en-AU", quality: 1)]
        let sorted = VoiceSelector.sortedEnglishVoices(from: voices)
        XCTAssertEqual(sorted.map(\.identifier), ["au-karen", "au-lee", "au-cat", "us"])
    }

    func testConfigureAndPreviewApplyCustomRateAndPitch() {
        let output = FakeOutput()
        let service = SpeechService(output: output, installedVoices: { [] })
        service.configure(voiceIdentifier: nil, rate: 0.35, pitch: 1.25)
        service.speak("hello")
        XCTAssertEqual(output.utterances.last?.rate ?? 0, 0.35, accuracy: 0.001)
        XCTAssertEqual(output.utterances.last?.pitchMultiplier ?? 0, 1.25, accuracy: 0.001)

        service.speakPreview("testing", voiceIdentifier: nil, rate: 0.55, pitch: 0.9)
        XCTAssertEqual(output.utterances.last?.rate ?? 0, 0.55, accuracy: 0.001)
        XCTAssertEqual(output.utterances.last?.pitchMultiplier ?? 0, 0.9, accuracy: 0.001)
    }

    func testStopClearsTheSpeakingFlag() {
        let output = FakeOutput()
        let service = SpeechService(output: output, installedVoices: { [] })
        service.speak("I want more", kind: .message)
        service.stop()
        XCTAssertFalse(service.isSpeakingMessage)
        XCTAssertEqual(output.events.last, .stop)
    }
}
