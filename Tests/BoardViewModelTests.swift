import UIKit
import XCTest
@testable import SCTalk

/// US-02 and US-03: tap to speak, message bar, Speak, speak-on-select setting; grid size and first-run setup.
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
        XCTAssertEqual(model.preset, .grid4x4)
        XCTAssertEqual(model.item(row: 0, column: 0)?.label, "I")
        XCTAssertEqual(model.item(row: 3, column: 3)?.label, "something else")
        XCTAssertNil(model.item(row: 4, column: 0), "he is hidden in 4x4")
    }

    // Speech never cuts off a message

    func testTapWhileAMessageIsBeingSpokenIsIgnored() throws {
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker)
        try tap("i", on: model)
        try tap("want", on: model)
        model.speakMessage()
        speaker.isSpeakingMessage = true // the synthesizer is now reading "I want"
        let spokenBefore = speaker.spoken

        try tap("more", on: model)

        XCTAssertEqual(speaker.spoken, spokenBefore, "a tap must not speak over the message")
        XCTAssertEqual(model.messageText, "I want", "the ignored tap adds nothing")
    }

    func testTapsWorkAgainWhenTheMessageHasFinished() throws {
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker)
        try tap("want", on: model)
        speaker.isSpeakingMessage = true
        try tap("more", on: model)
        speaker.isSpeakingMessage = false
        try tap("more", on: model)
        XCTAssertEqual(model.messageText, "want more")
        XCTAssertEqual(speaker.spoken.last, "more")
    }

    func testSpeakMessageIsSentAsAMessageAndTappedWordsAsWords() throws {
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker)
        try tap("want", on: model)
        model.speakMessage()
        XCTAssertEqual(speaker.kinds, [.word, .message])
    }

    func testClearWhileSpeakingStopsTheMessageAndFreesTheBoard() throws {
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker)
        try tap("want", on: model)
        speaker.isSpeakingMessage = true
        model.clearMessage()
        try tap("go", on: model)
        XCTAssertEqual(model.messageText, "go")
    }

    // Grid size and first-run setup

    func testFirstRunStartsWith4x4AndSetupNotDone() {
        let settings = AppSettings(defaults: defaults)
        XCTAssertEqual(settings.gridPreset, .grid4x4)
        XCTAssertFalse(settings.hasCompletedSetup)
    }

    func testCompletingSetupStoresTheChoiceOnTheDevice() {
        let settings = AppSettings(defaults: defaults)
        settings.completeSetup(with: .grid8x8)
        let reloaded = AppSettings(defaults: defaults)
        XCTAssertTrue(reloaded.hasCompletedSetup)
        XCTAssertEqual(reloaded.gridPreset, .grid8x8)
    }

    func testAcceptingTheDefaultInSetupKeeps4x4() {
        let settings = AppSettings(defaults: defaults)
        settings.completeSetup(with: .default)
        XCTAssertEqual(AppSettings(defaults: defaults).gridPreset, .grid4x4)
        XCTAssertTrue(AppSettings(defaults: defaults).hasCompletedSetup)
    }

    func testUnknownStoredPresetFallsBackTo4x4() {
        defaults.set("12x12", forKey: AppSettings.gridPresetKey)
        XCTAssertEqual(AppSettings(defaults: defaults).gridPreset, .grid4x4)
    }

    func testChangingThePresetOnlyMasksNeverMoves() throws {
        let model = try makeModel(speaker: FakeSpeaker())
        let seats: [(row: Int, column: Int, label: String)] = [(0, 0, "I"), (0, 3, "not"), (3, 3, "something else")]
        for preset in [GridPreset.grid4x4, .grid6x6, .grid8x8, .grid4x4] {
            model.settings.gridPreset = preset
            XCTAssertEqual(model.preset, preset)
            for seat in seats {
                XCTAssertEqual(model.item(row: seat.row, column: seat.column)?.label, seat.label,
                               "\(seat.label) moved in \(preset.rawValue)")
            }
        }
        model.settings.gridPreset = .grid8x8
        XCTAssertEqual(model.item(row: 7, column: 7)?.label, "we")
        model.settings.gridPreset = .grid6x6
        XCTAssertNil(model.item(row: 7, column: 7))
        XCTAssertEqual(model.item(row: 5, column: 5)?.label, "what")
        model.settings.gridPreset = .grid8x8
        XCTAssertEqual(model.item(row: 7, column: 5)?.label, "open")
    }

    func testChangingThePresetKeepsTheMessage() throws {
        let model = try makeModel(speaker: FakeSpeaker(), speakOnSelect: false)
        try tap("want", on: model)
        model.settings.gridPreset = .grid8x8
        XCTAssertEqual(model.messageText, "want")
    }

    func testEditLockStartsLockedAndSupportsHoldAndOptionalPIN() throws {
        let store = InMemoryPinStore()
        let lock = EditLock(store: store)
        XCTAssertFalse(lock.isUnlocked, "US-14: edit lock must start locked")
        XCTAssertFalse(lock.hasPIN)

        // Setting a PIN while locked is rejected
        XCTAssertThrowsError(try lock.setPIN("1234"))

        // Without a PIN, press-and-hold unlocks
        XCTAssertTrue(lock.unlockByHold())
        XCTAssertTrue(lock.isUnlocked)

        // Invalid PINs are rejected; valid 4-digit PIN is saved
        XCTAssertThrowsError(try lock.setPIN("12"))
        XCTAssertThrowsError(try lock.setPIN("abcd"))
        try lock.setPIN("2468")
        XCTAssertTrue(lock.hasPIN)

        // Locking requires the PIN; hold alone no longer unlocks
        lock.lock()
        XCTAssertFalse(lock.isUnlocked)
        XCTAssertFalse(lock.unlockByHold())
        XCTAssertFalse(lock.unlock(pin: "0000"))
        XCTAssertFalse(lock.isUnlocked)
        XCTAssertTrue(lock.unlock(pin: "2468"))
        XCTAssertTrue(lock.isUnlocked)

        // Removing the PIN restores press-and-hold unlock
        try lock.removePIN()
        XCTAssertFalse(lock.hasPIN)
        lock.lock()
        XCTAssertTrue(lock.unlockByHold())
    }

    // US-07: fringe navigation stays on the fringe page; Home returns to core board

    func testSelectingAFringeWordSpeaksAddsAndStaysOnTheFringePage() throws {
        let speaker = FakeSpeaker()
        let model = try makeModel(speaker: speaker)
        let feelings = try XCTUnwrap(model.folders.first { $0.id == "feelings" })
        model.openFolder(feelings)
        XCTAssertEqual(model.activeFolderID, "feelings")
        XCTAssertFalse(model.isOnHomeBoard)

        let iLike = try XCTUnwrap(feelings.words.first { $0.label == "I like" })
        model.select(iLike)

        XCTAssertEqual(model.activeFolderID, "feelings", "US-07: stay on fringe page after selecting a word")
        XCTAssertEqual(model.messageText, "I like")
        XCTAssertEqual(speaker.spoken, ["I like"])

        model.returnHome()
        XCTAssertNil(model.activeFolderID)
        XCTAssertTrue(model.isOnHomeBoard)
        XCTAssertEqual(model.messageText, "I like", "Returning home keeps the message bar")
    }

    // US-16: local custom photo override store

    func testCustomPhotoStoreReplacesAndResetsAnyExistingButtonLocally() throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("SCTalkPhotoTest-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let store = CustomPhotoStore(directory: tmp)
        XCTAssertFalse(store.hasCustomPhoto(for: "happy"))

        // Build a tiny 2x2 PNG in memory
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2))
        let img = renderer.image { ctx in
            UIColor.systemBlue.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        }
        let data = try XCTUnwrap(img.pngData())

        try store.setPhoto(data, for: "happy")
        XCTAssertTrue(store.hasCustomPhoto(for: "happy"))
        XCTAssertNotNil(store.image(for: "happy"))

        // Persists across reloads on device
        let reloaded = CustomPhotoStore(directory: tmp)
        XCTAssertTrue(reloaded.hasCustomPhoto(for: "happy"))
        XCTAssertNotNil(reloaded.image(for: "happy"))

        // Reset restores bundled symbol
        try reloaded.removePhoto(for: "happy")
        XCTAssertFalse(reloaded.hasCustomPhoto(for: "happy"))
        XCTAssertNil(reloaded.image(for: "happy"))

        // Rejects invalid image data and path traversal ids
        XCTAssertThrowsError(try reloaded.setPhoto(Data("not an image".utf8), for: "happy"))
        XCTAssertThrowsError(try reloaded.setPhoto(data, for: "../escape"))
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
