import UIKit
import XCTest
@testable import SCTalk

/// Unit tests covering the bundled v1 features:
/// US-05 (voice picker), US-06 (rate & pitch), US-15 (personal words & hiding),
/// US-17 (Files backup & restore excluding PIN), US-21 (offline search), US-22 (tap vs press-and-hold).
@MainActor
final class V1FeatureTests: XCTestCase {
    private var tempDir: URL!
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "org.sc.aac.v1tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("sctalk-v1tests-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        try? FileManager.default.removeItem(at: tempDir)
        super.tearDown()
    }

    private func makePNGData() -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8))
        return renderer.pngData { ctx in
            UIColor.systemBlue.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
    }

    // MARK: US-05, US-06, US-22 Settings persistence

    func testVoiceRatePitchAndSelectionModePersistAndReset() {
        let settings = AppSettings(defaults: defaults)
        XCTAssertNil(settings.selectedVoiceIdentifier)
        XCTAssertEqual(settings.speechRate, SpeechService.defaultRate, accuracy: 0.001)
        XCTAssertEqual(settings.speechPitch, SpeechService.defaultPitch, accuracy: 0.001)
        XCTAssertEqual(settings.selectionMode, .tap)
        XCTAssertEqual(settings.holdDurationSeconds, AppSettings.defaultHoldDurationSeconds, accuracy: 0.001)

        settings.selectedVoiceIdentifier = "com.apple.voice.enhanced.en-AU.Karen"
        settings.speechRate = 0.35
        settings.speechPitch = 1.2
        settings.selectionMode = .hold
        settings.holdDurationSeconds = 0.9

        let reloaded = AppSettings(defaults: defaults)
        XCTAssertEqual(reloaded.selectedVoiceIdentifier, "com.apple.voice.enhanced.en-AU.Karen")
        XCTAssertEqual(reloaded.speechRate, 0.35, accuracy: 0.001)
        XCTAssertEqual(reloaded.speechPitch, 1.2, accuracy: 0.001)
        XCTAssertEqual(reloaded.selectionMode, .hold)
        XCTAssertEqual(reloaded.holdDurationSeconds, 0.9, accuracy: 0.001)

        reloaded.resetSpeechRate()
        reloaded.resetSpeechPitch()
        XCTAssertEqual(reloaded.speechRate, SpeechService.defaultRate, accuracy: 0.001)
        XCTAssertEqual(reloaded.speechPitch, SpeechService.defaultPitch, accuracy: 0.001)
    }

    func testSettingsClampOutOfRangeValues() {
        let settings = AppSettings(defaults: defaults)
        settings.speechRate = 99
        XCTAssertEqual(settings.speechRate, AppSettings.maxSpeechRate, accuracy: 0.001)
        settings.speechPitch = 0.01
        XCTAssertEqual(settings.speechPitch, AppSettings.minSpeechPitch, accuracy: 0.001)
        settings.holdDurationSeconds = 10
        XCTAssertEqual(settings.holdDurationSeconds, AppSettings.maxHoldDurationSeconds, accuracy: 0.001)
    }

    // MARK: US-15 Personal words and hiding

    func testAddPersonalWordToFringeWithoutTouchingCore() throws {
        let storeURL = tempDir.appendingPathComponent("personal.json")
        let store = PersonalVocabularyStore(fileURL: storeURL)
        let added = try store.addWord(folderID: "people", label: "Grandma", spoken: "Grandma Rose", symbol: "mulberry/mum")
        XCTAssertEqual(added.folderID, "people")
        XCTAssertEqual(added.spoken, "Grandma Rose")
        XCTAssertEqual(added.source, .mulberry)

        // Rejects empty label and core "home" folder.
        XCTAssertThrowsError(try store.addWord(folderID: "people", label: "   "))
        XCTAssertThrowsError(try store.addWord(folderID: CoreBoard.homeFolder, label: "Test"))

        // Reloads from disk.
        let reloaded = PersonalVocabularyStore(fileURL: storeURL)
        XCTAssertEqual(reloaded.words(inFolder: "people").count, 1)
        XCTAssertEqual(reloaded.words(inFolder: "people").first?.label, "Grandma")
    }

    func testHidingCoreWordLeavesBlankSeatWithoutMovingNeighbours() throws {
        let data = try VocabularyData.loadBundled()
        let settings = AppSettings(defaults: defaults)
        settings.gridPreset = .grid4x4
        let store = PersonalVocabularyStore(fileURL: tempDir.appendingPathComponent("personal.json"))
        let model = BoardViewModel(data: data,
                                   settings: settings,
                                   photos: CustomPhotoStore(directory: tempDir.appendingPathComponent("photos")),
                                   personalVocabulary: store,
                                   speaker: FakeSpeaker())

        let want = try XCTUnwrap(model.item(row: 0, column: 1))
        let stop = try XCTUnwrap(model.item(row: 0, column: 2))
        XCTAssertEqual(want.label, "want")
        XCTAssertEqual(stop.label, "stop")

        try store.setHidden(true, for: want.id)
        XCTAssertNil(model.item(row: 0, column: 1), "hidden core word leaves a blank seat")
        XCTAssertEqual(model.item(row: 0, column: 2)?.id, stop.id, "neighbours never shift")

        try store.setHidden(false, for: want.id)
        XCTAssertEqual(model.item(row: 0, column: 1)?.id, want.id, "unhiding restores exact seat")
    }

    // MARK: US-21 Offline search

    func testOfflineSearchFindsCoreFringeAndPersonalWordsAndExcludesHidden() throws {
        let data = try VocabularyData.loadBundled()
        let settings = AppSettings(defaults: defaults)
        settings.gridPreset = .grid4x4
        let store = PersonalVocabularyStore(fileURL: tempDir.appendingPathComponent("personal.json"))
        let speaker = FakeSpeaker()
        let model = BoardViewModel(data: data,
                                   settings: settings,
                                   photos: CustomPhotoStore(directory: tempDir.appendingPathComponent("photos")),
                                   personalVocabulary: store,
                                   speaker: speaker)

        _ = try store.addWord(folderID: "people", label: "Nanna Rosie")
        let personalHits = model.searchWords(matching: "nanna rosie")
        XCTAssertEqual(personalHits.map(\.label), ["Nanna Rosie"])
        XCTAssertEqual(personalHits.first?.locationLabel, "People")

        // Tapping a search result speaks and adds to the message bar.
        model.select(try XCTUnwrap(personalHits.first))
        XCTAssertEqual(model.messageText, "Nanna Rosie")
        XCTAssertEqual(speaker.spoken, ["Nanna Rosie"])

        // Hiding a word removes it from search results.
        let wantItem = try XCTUnwrap(model.item(row: 0, column: 1))
        try store.setHidden(true, for: wantItem.id)
        XCTAssertFalse(model.searchWords(matching: "want").contains { $0.id == wantItem.id })
    }

    // MARK: US-17 Backup and restore round-trip (excluding Keychain PIN)

    func testBackupExportAndRestoreRoundTripExcludesPIN() throws {
        let settingsA = AppSettings(defaults: defaults)
        settingsA.gridPreset = .grid6x6
        settingsA.speakOnSelect = false
        settingsA.selectedVoiceIdentifier = "com.apple.voice.compact.en-AU.Karen"
        settingsA.speechRate = 0.38
        settingsA.speechPitch = 1.15
        settingsA.selectionMode = .hold
        settingsA.holdDurationSeconds = 0.8

        let storeA = PersonalVocabularyStore(fileURL: tempDir.appendingPathComponent("personalA.json"))
        let added = try storeA.addWord(folderID: "people", label: "Ollie")
        try storeA.setHidden(true, for: "want")

        let photosA = CustomPhotoStore(directory: tempDir.appendingPathComponent("photosA"))
        try photosA.setPhoto(makePNGData(), for: added.id)

        let pinStore = InMemoryPinStore()
        let editLock = EditLock(store: pinStore)
        _ = editLock.unlockByHold()
        try editLock.setPIN("4829")

        let backup = BackupService.createBackup(settings: settingsA,
                                                personalVocabulary: storeA,
                                                photos: photosA)
        let encoded = try BackupService.encode(backup)
        let encodedString = String(data: encoded, encoding: .utf8) ?? ""
        XCTAssertFalse(encodedString.contains("4829"), "Backup must never contain the Keychain PIN")

        let decoded = try BackupService.decode(encoded)
        XCTAssertEqual(decoded.personalWords.map(\.label), ["Ollie"])
        XCTAssertEqual(decoded.hiddenWordIDs, ["want"])
        XCTAssertNotNil(decoded.customPhotosBase64[added.id])

        // Restore into fresh stores and verify everything matches while PIN stays untouched.
        let suiteB = "org.sc.aac.v1tests.restore.\(UUID().uuidString)"
        let defaultsB = UserDefaults(suiteName: suiteB)!
        defer { defaultsB.removePersistentDomain(forName: suiteB) }
        let settingsB = AppSettings(defaults: defaultsB)
        let storeB = PersonalVocabularyStore(fileURL: tempDir.appendingPathComponent("personalB.json"))
        let photosB = CustomPhotoStore(directory: tempDir.appendingPathComponent("photosB"))

        try BackupService.restore(decoded, to: settingsB, personalVocabulary: storeB, photos: photosB)

        XCTAssertEqual(settingsB.gridPreset, .grid6x6)
        XCTAssertFalse(settingsB.speakOnSelect)
        XCTAssertEqual(settingsB.selectedVoiceIdentifier, "com.apple.voice.compact.en-AU.Karen")
        XCTAssertEqual(settingsB.speechRate, 0.38, accuracy: 0.001)
        XCTAssertEqual(settingsB.speechPitch, 1.15, accuracy: 0.001)
        XCTAssertEqual(settingsB.selectionMode, .hold)
        XCTAssertEqual(settingsB.holdDurationSeconds, 0.8, accuracy: 0.001)
        XCTAssertEqual(storeB.words(inFolder: "people").map(\.label), ["Ollie"])
        XCTAssertTrue(storeB.isHidden("want"))
        XCTAssertTrue(photosB.hasCustomPhoto(for: added.id))
        XCTAssertEqual(pinStore.loadPIN(), "4829", "Restoring a backup must never alter the Keychain PIN")
    }
}
