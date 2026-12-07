import XCTest
@testable import SCTalk

/// US-02 and US-03: tap to speak, message bar, Speak, speak-on-select setting.
@MainActor
final class BoardViewModelTests: XCTestCase {
    /// A fresh, empty settings store for every test (XCTest makes a new instance per test).
    private let defaults = UserDefaults(suiteName: "SCTalkTests-\(UUID().uuidString)")!

    private func makeModel(speaker: FakeSpeaker, speakOnSelect: Bool? = nil) throws -> BoardViewModel {
        let settings = AppSettings(defaults: defaults)
        if let speakOnSelect { settings.speakOnSelect = speakOnSelect }
        return BoardViewModel(data: try VocabularyData.loadBundled(), settings: settings, speaker: speaker)
    }

    private func tap(_ id: String, on model: BoardViewModel) throws {
        let item = try XCTUnwrap(model.data?.board.items.first { $0.id == id }, "No cell \(id)")
        model.select(item)
    }

    // US-02

    func testSpeakOnSelectIsOnByDefault() {
        XCTAssertTrue(AppSettings(defaults: defaults).speakOnSelect)
    }

    func testTappingWantSpeaksWant() throws {
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker)
        try tap("want", on: model)
        XCTAssertEqual(speaker.spoken, ["want"])
    }

    func testTappingASecondWordSpeaksThatWord() throws {
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker)
        try tap("want", on: model)
        try tap("more", on: model)
        XCTAssertEqual(speaker.spoken, ["want", "more"])
    }

    // US-03

    func testTappingIWantMoreBuildsTheMessage() throws {
        let model = try makeModel(speaker: FakeSpeaker())
        for id in ["i", "want", "more"] { try tap(id, on: model) }
        XCTAssertEqual(model.messageText, "I want more")
        XCTAssertEqual(model.spokenMessage, "I want more")
    }

    func testSpeakSpeaksTheWholeMessage() throws {
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker, speakOnSelect: false)
        for id in ["i", "want", "more"] { try tap(id, on: model) }
        model.speakMessage()
        XCTAssertEqual(speaker.spoken, ["I want more"])
    }

    func testWithSpeakOnSelectOffTappingAddsButDoesNotSpeak() throws {
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker, speakOnSelect: false)
        try tap("want", on: model)
        XCTAssertEqual(model.messageText, "want")
        XCTAssertTrue(speaker.spoken.isEmpty)
    }

    func testWithSpeakOnSelectOnTappingSpeaksAndAdds() throws {
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker, speakOnSelect: true)
        try tap("go", on: model)
        XCTAssertEqual(model.messageText, "go")
        XCTAssertEqual(speaker.spoken, ["go"])
    }

    func testSpeakDoesNothingWhenTheMessageIsEmpty() throws {
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker)
        XCTAssertFalse(model.canSpeak)
        model.speakMessage()
        XCTAssertTrue(speaker.spoken.isEmpty)
    }

    // US-04 (partly): Delete last word and Clear, and tapping the message bar.

    func testDeleteRemovesOnlyTheLastWordAndDoesNotSpeak() throws {
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker, speakOnSelect: false)
        for id in ["i", "want", "more"] { try tap(id, on: model) }
        model.deleteLastWord()
        XCTAssertEqual(model.messageText, "I want")
        XCTAssertTrue(speaker.spoken.isEmpty)
    }

    func testDeleteOnAnEmptyMessageDoesNothing() throws {
        let model = try makeModel(speaker: FakeSpeaker())
        model.deleteLastWord()
        XCTAssertEqual(model.messageText, "")
        XCTAssertFalse(model.canEdit)
    }

    func testClearEmptiesTheMessageAndStopsSpeech() throws {
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker, speakOnSelect: false)
        for id in ["i", "want"] { try tap(id, on: model) }
        XCTAssertTrue(model.canEdit)
        model.clearMessage()
        XCTAssertEqual(model.messageText, "")
        XCTAssertFalse(model.canSpeak)
        XCTAssertEqual(speaker.stopCount, 1)
    }

    func testTappingTheMessageBarSpeaksTheMessage() throws {
        // The bar's action is the same as Speak's: `speakMessage()`.
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker, speakOnSelect: false)
        for id in ["i", "want", "more"] { try tap(id, on: model) }
        model.speakMessage()
        XCTAssertEqual(speaker.spoken, ["I want more"])
    }

    func testDeleteThenSpeakSpeaksTheShortenedMessage() throws {
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker, speakOnSelect: false)
        for id in ["i", "want", "more"] { try tap(id, on: model) }
        model.deleteLastWord()
        model.speakMessage()
        XCTAssertEqual(speaker.spoken, ["I want"])
    }

    func testSpeakOnSelectSettingPersists() {
        let settings = AppSettings(defaults: defaults)
        settings.speakOnSelect = false
        XCTAssertFalse(AppSettings(defaults: defaults).speakOnSelect)
    }

    func testHomeBoardSeatsComeFromTheDefaultPreset() throws {
        let model = try makeModel(speaker: FakeSpeaker())
        XCTAssertEqual(model.preset, .grid6x6)
        XCTAssertEqual(model.item(row: 0, column: 0)?.label, "I")
        XCTAssertNil(model.item(row: 6, column: 0))
    }

    func testFailedLoadIsReported() {
        let model = BoardViewModel(data: nil, settings: AppSettings(defaults: defaults), speaker: FakeSpeaker())
        XCTAssertTrue(model.loadFailed)
    }
}

/// Configuration.
final class AppConfigTests: XCTestCase {
    func testPrivacyURLMustBeHTTPS() {
        let key = AppConfig.privacyPolicyURLKey
        XCTAssertEqual(AppConfig.parsePrivacyPolicyURL(from: [key: "https://example.org/privacy"])?.host, "example.org")
        XCTAssertNil(AppConfig.parsePrivacyPolicyURL(from: [key: "http://example.org/privacy"]))
        XCTAssertNil(AppConfig.parsePrivacyPolicyURL(from: [key: ""]))
        XCTAssertNil(AppConfig.parsePrivacyPolicyURL(from: [:]))
        XCTAssertNil(AppConfig.parsePrivacyPolicyURL(from: nil))
    }

    func testBuiltAppHasAPrivacyPolicyURL() {
        XCTAssertNotNil(AppConfig.privacyPolicyURL)
    }
}
