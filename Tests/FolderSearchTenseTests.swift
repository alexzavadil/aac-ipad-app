import SwiftUI
import XCTest
@testable import SCTalk

/// Unit tests for:
/// 1. Folder/fringe 8x8 grid geometry matching Home + paging when > 64 words.
/// 2. Search upgrades (exact-match detection, add any word to message bar, save as button).
/// 3. Optional Australian English verb tenses (off by default, persistence, backup compatibility, selection).
@MainActor
final class FolderSearchTenseTests: XCTestCase {
    private var tempDir: URL!
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "org.sc.aac.fsttests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("sctalk-fsttests-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        try? FileManager.default.removeItem(at: tempDir)
        super.tearDown()
    }

    private func makeModel(speaker: FakeSpeaker = FakeSpeaker()) throws -> (BoardViewModel, AppSettings, PersonalVocabularyStore) {
        let data = try VocabularyData.loadBundled()
        let settings = AppSettings(defaults: defaults)
        let store = PersonalVocabularyStore(fileURL: tempDir.appendingPathComponent("personal.json"))
        let photos = CustomPhotoStore(directory: tempDir.appendingPathComponent("photos"))
        let model = BoardViewModel(data: data,
                                   settings: settings,
                                   photos: photos,
                                   personalVocabulary: store,
                                   speaker: speaker)
        return (model, settings, store)
    }

    // MARK: 1. Folder 8x8 layout & paging

    func testFolderGridUsesExactSameEightByEightGeometryAsHome() {
        XCTAssertEqual(FringePageLayout.cellsPerPage, 64)
        XCTAssertEqual(FringePageLayout.itemIndex(row: 0, column: 0), 0)
        XCTAssertEqual(FringePageLayout.itemIndex(row: 0, column: 7), 7)
        XCTAssertEqual(FringePageLayout.itemIndex(row: 1, column: 0), 8)
        XCTAssertEqual(FringePageLayout.itemIndex(row: 7, column: 7), 63)

        // iPad 9th gen landscape & portrait grid areas produce identical cell sizes for Home and folders.
        let landscapeArea = CGSize(width: 1080 - 16, height: 810 - 20 - 50 - 8 - 76 - 60 - 16)
        let homeLandscape = BoardGridLayout(available: landscapeArea)
        let folderLandscape = BoardGridLayout(available: landscapeArea)
        XCTAssertEqual(homeLandscape, folderLandscape)
        XCTAssertFalse(folderLandscape.needsScrolling)
    }

    func testFolderPagingSplitsWordsBeyondSixtyFour() {
        XCTAssertEqual(FringePageLayout.pageCount(forItemCount: 0), 1)
        XCTAssertEqual(FringePageLayout.pageCount(forItemCount: 39), 1)
        XCTAssertEqual(FringePageLayout.pageCount(forItemCount: 64), 1)
        XCTAssertEqual(FringePageLayout.pageCount(forItemCount: 65), 2)
        XCTAssertEqual(FringePageLayout.pageCount(forItemCount: 129), 3)

        let items = Array(0..<70)
        XCTAssertEqual(FringePageLayout.slice(items, page: 0).count, 64)
        XCTAssertEqual(FringePageLayout.slice(items, page: 1), Array(64..<70))
        XCTAssertEqual(FringePageLayout.slice(items, page: 99), Array(64..<70))
    }

    // MARK: 2. Search upgrades

    func testSearchExactMatchDetectionAndCustomWordSpeech() throws {
        let speaker = FakeSpeaker()
        let (model, settings, store) = try makeModel(speaker: speaker)
        settings.gridPreset = .grid4x4

        XCTAssertTrue(model.hasExactVisibleMatch(for: "want"))
        XCTAssertTrue(model.hasExactVisibleMatch(for: "WANT"))
        XCTAssertTrue(model.hasExactVisibleMatch(for: "apple")) // in Food and drink
        XCTAssertFalse(model.hasExactVisibleMatch(for: "tell"))

        // Hiding a word makes it no longer an exact visible match.
        try store.setHidden(true, for: "want")
        XCTAssertFalse(model.hasExactVisibleMatch(for: "want"))

        // Adding an unmatched word speaks and appends to the message bar.
        model.speakAndAddCustomWord("  tell ")
        XCTAssertEqual(model.messageText, "tell")
        XCTAssertEqual(speaker.spoken, ["tell"])

        // Saving it as a personal word makes it an exact visible match.
        _ = try store.addWord(folderID: "activities", label: "tell", spoken: "tell")
        XCTAssertTrue(model.hasExactVisibleMatch(for: "tell"))
    }

    // MARK: 3. Optional verb tenses

    func testVerbInflectorAustralianEnglishIrregularsAndRegulars() {
        XCTAssertEqual(VerbInflector.forms(for: "go", colourKey: "green"), ["go", "goes", "going", "went"])
        XCTAssertEqual(VerbInflector.forms(for: "eat", colourKey: "green"), ["eat", "eats", "eating", "ate"])
        XCTAssertEqual(VerbInflector.forms(for: "drink", colourKey: "green"), ["drink", "drinks", "drinking", "drank"])
        XCTAssertEqual(VerbInflector.forms(for: "see", colourKey: "green"), ["see", "sees", "seeing", "saw"])
        XCTAssertEqual(VerbInflector.forms(for: "put", colourKey: "green"), ["put", "puts", "putting"])
        XCTAssertEqual(VerbInflector.forms(for: "is", colourKey: "green"), ["is", "am", "are", "was", "were"])
        XCTAssertEqual(VerbInflector.forms(for: "can", colourKey: "green"), ["can", "could"])
        XCTAssertEqual(VerbInflector.forms(for: "worship", colourKey: "green"), ["worship", "worships", "worshipping", "worshipped"])
        XCTAssertEqual(VerbInflector.forms(for: "travel", colourKey: "green"), ["travel", "travels", "travelling", "travelled"])

        // Regular Australian English fallback for custom verbs (including -l doubling & -y -> -ies/-ied).
        XCTAssertEqual(VerbInflector.forms(for: "hop", colourKey: "green"), ["hop", "hops", "hopping", "hopped"])
        XCTAssertEqual(VerbInflector.forms(for: "try", colourKey: "green"), ["try", "tries", "trying", "tried"])
        XCTAssertEqual(VerbInflector.forms(for: "model", colourKey: "green"), ["model", "models", "modelling", "modelled"])

        // Non-verbs and multi-word phrases return nil.
        XCTAssertNil(VerbInflector.forms(for: "apple", colourKey: "orange"))
        XCTAssertNil(VerbInflector.forms(for: "I like", colourKey: "green"))
        XCTAssertNil(VerbInflector.forms(for: "line up", colourKey: "green"))
    }

    func testVerbTensesSettingDefaultsOffAndRoundTripsThroughBackup() throws {
        let settings = AppSettings(defaults: defaults)
        XCTAssertFalse(settings.verbTensesEnabled, "Verb tenses must be off by default")

        settings.verbTensesEnabled = true
        XCTAssertTrue(AppSettings(defaults: defaults).verbTensesEnabled)

        let store = PersonalVocabularyStore(fileURL: tempDir.appendingPathComponent("p.json"))
        let photos = CustomPhotoStore(directory: tempDir.appendingPathComponent("ph"))
        let backup = BackupService.createBackup(settings: settings, personalVocabulary: store, photos: photos)
        let data = try BackupService.encode(backup)
        let decoded = try BackupService.decode(data)
        XCTAssertTrue(decoded.verbTensesEnabled)

        // Backward compatibility: older backups missing verbTensesEnabled decode cleanly as false.
        var dict = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        dict.removeValue(forKey: "verbTensesEnabled")
        let legacyJSON = try JSONSerialization.data(withJSONObject: dict)
        let legacyDecoded = try BackupService.decode(legacyJSON)
        XCTAssertFalse(legacyDecoded.verbTensesEnabled)
    }

    func testVerbTenseSelectionFromCoreAndFringe() throws {
        let speaker = FakeSpeaker()
        let (model, settings, _) = try makeModel(speaker: speaker)
        settings.gridPreset = .grid4x4

        let goItem = try XCTUnwrap(model.item(row: 1, column: 1))
        XCTAssertEqual(goItem.label, "go")

        // Default (off): tapping "go" speaks and appends immediately.
        model.select(goItem)
        XCTAssertNil(model.activeVerbPrompt)
        XCTAssertEqual(model.messageText, "go")
        XCTAssertEqual(speaker.spoken, ["go"])

        // Enabled: tapping "go" opens prompt, choosing "went" speaks & appends "went".
        model.clearMessage()
        settings.verbTensesEnabled = true
        model.select(goItem)
        XCTAssertEqual(model.activeVerbPrompt?.forms, ["go", "goes", "going", "went"])
        XCTAssertEqual(model.messageText, "")

        model.selectVerbForm("went")
        XCTAssertNil(model.activeVerbPrompt)
        XCTAssertEqual(model.messageText, "went")
        XCTAssertEqual(speaker.spoken.last, "went")

        // From a fringe folder: tapping green verb "eat" opens prompt, choosing "ate" returns to core Home board.
        let food = try XCTUnwrap(model.folders.first { $0.id == "food-and-drink" })
        let eat = try XCTUnwrap(food.words.first { $0.label == "eat" })
        model.openFolder(food)
        XCTAssertFalse(model.isOnHomeBoard)

        model.select(eat, in: food)
        XCTAssertEqual(model.activeVerbPrompt?.forms, ["eat", "eats", "eating", "ate"])
        XCTAssertEqual(model.activeVerbPrompt?.fromFringe, true)

        model.selectVerbForm("ate")
        XCTAssertNil(model.activeVerbPrompt)
        XCTAssertEqual(model.messageText, "went ate")
        XCTAssertEqual(speaker.spoken.last, "ate")
        XCTAssertTrue(model.isOnHomeBoard, "Choosing a fringe verb tense returns to the core home board")
    }
}
