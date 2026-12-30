import SwiftUI
import XCTest
@testable import SCTalk

final class KeyboardThemesSubfoldersTests: XCTestCase {

    // MARK: - Feature 1: Offline WordPredictor & Typing Keyboard

    func testWordPredictorSuggestsAustralianEnglishWordsOffline() {
        let predictor = WordPredictor(boardWords: ["want", "water"], personalWords: [])
        XCTAssertTrue(predictor.suggestions(for: "colou").contains("colour"))
        XCTAssertTrue(predictor.suggestions(for: "favou").contains("favourite"))
        XCTAssertTrue(predictor.suggestions(for: "neigh").contains("neighbour"))
        XCTAssertTrue(predictor.suggestions(for: "petr").contains("petrol"))
        XCTAssertTrue(predictor.suggestions(for: "bisc").contains("biscuit"))
    }

    func testWordPredictorPrioritisesPersonalWordsOverGeneralDictionary() {
        let predictor = WordPredictor(boardWords: ["ball", "bath"], personalWords: ["Barnaby"])
        let suggestions = predictor.suggestions(for: "bar", limit: 6)
        XCTAssertEqual(suggestions.first, "Barnaby")
    }

    func testWordPredictorHandlesEmptyTrailingSpaceAndNoMatch() {
        let predictor = WordPredictor(boardWords: ["hello"], personalWords: ["Harriet"])
        XCTAssertTrue(predictor.suggestions(for: "").isEmpty)
        XCTAssertTrue(predictor.suggestions(for: "   ").isEmpty)
        XCTAssertTrue(predictor.suggestions(for: "hello ").isEmpty)
        XCTAssertTrue(predictor.suggestions(for: "zxqjv").isEmpty)
    }

    func testWordPredictorAppliesSuggestionInSingleWordAndSentence() {
        XCTAssertEqual(WordPredictor.applyingSuggestion("favourite", to: "favou"), "favourite ")
        XCTAssertEqual(WordPredictor.applyingSuggestion("biscuit", to: "I want a bisc"), "I want a biscuit ")
        XCTAssertEqual(WordPredictor.applyingSuggestion("colour", to: "My fav col"), "My fav colour ")
    }

    @MainActor
    func testBoardViewModelSpeakDraftTextAndPredictorIncludesPersonalSubfolderWords() throws {
        let defaults = UserDefaults(suiteName: "test.keyboard.\(UUID().uuidString)")!
        let settings = AppSettings(defaults: defaults)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let personal = PersonalVocabularyStore(fileURL: dir.appendingPathComponent("personal.json"))
        let photos = CustomPhotoStore(directory: dir.appendingPathComponent("photos"))
        let spy = SpySpeaker()
        let vocab = try VocabularyData.loadBundled()

        let sub = try personal.addSubfolder(parentFolderID: "food-and-drink", label: "Fruit")
        try personal.addWord(folderID: sub.id, label: "Passionfruit")

        let model = BoardViewModel(data: vocab, settings: settings, photos: photos, personalVocabulary: personal, speaker: spy)
        let predictor = model.makeWordPredictor()
        XCTAssertEqual(predictor.suggestions(for: "passi").first, "Passionfruit")

        model.speakDraftText("I like passionfruit")
        XCTAssertEqual(spy.spoken, ["I like passionfruit"])
        XCTAssertEqual(spy.kinds, [.message])
    }

    // MARK: - Feature 2: High-Contrast & Dark Mode Themes

    func testBoardThemeUsesLightSymbolPlateInDarkModeAndThickerBordersInHighContrast() {
        let baseFill = Color(red: 0.95, green: 0.58, blue: 0.54)
        let baseText = Color(red: 0.1, green: 0.1, blue: 0.1)

        let lightNormal = BoardTheme.tileStyle(baseFill: baseFill, baseText: baseText, colorScheme: .light, highContrast: false, isNegation: false, showsTextOnly: false)
        XCTAssertFalse(lightNormal.usesLightSymbolPlate)
        XCTAssertEqual(lightNormal.borderWidth, BoardMetrics.standardBorderWidth)

        let lightHC = BoardTheme.tileStyle(baseFill: baseFill, baseText: baseText, colorScheme: .light, highContrast: true, isNegation: false, showsTextOnly: false)
        XCTAssertFalse(lightHC.usesLightSymbolPlate)
        XCTAssertGreaterThan(lightHC.borderWidth, lightNormal.borderWidth)
        XCTAssertEqual(lightHC.text, .black)

        let darkNormal = BoardTheme.tileStyle(baseFill: baseFill, baseText: baseText, colorScheme: .dark, highContrast: false, isNegation: false, showsTextOnly: false)
        XCTAssertTrue(darkNormal.usesLightSymbolPlate, "Dark mode must keep black-line symbols on a light badge plate")
        XCTAssertEqual(darkNormal.text, .white)

        let darkHC = BoardTheme.tileStyle(baseFill: baseFill, baseText: baseText, colorScheme: .dark, highContrast: true, isNegation: false, showsTextOnly: false)
        XCTAssertTrue(darkHC.usesLightSymbolPlate, "High-contrast dark mode must keep black-line symbols on a light badge plate")
        XCTAssertGreaterThan(darkHC.borderWidth, darkNormal.borderWidth)
    }

    @MainActor
    func testAppSettingsPersistsAppearanceModeAndHighContrast() {
        let suite = "test.themes.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!

        let s1 = AppSettings(defaults: defaults)
        XCTAssertEqual(s1.appearanceMode, .system)
        XCTAssertFalse(s1.highContrastEnabled)

        s1.appearanceMode = .dark
        s1.highContrastEnabled = true

        let s2 = AppSettings(defaults: defaults)
        XCTAssertEqual(s2.appearanceMode, .dark)
        XCTAssertTrue(s2.highContrastEnabled)
    }

    // MARK: - Feature 3: Subfolders inside Fringe Pages (US-23)

    @MainActor
    func testSubfolderLifecycleAndSingleLevelNestingRule() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = PersonalVocabularyStore(fileURL: dir.appendingPathComponent("personal.json"))

        // Cannot create inside Home
        XCTAssertThrowsError(try store.addSubfolder(parentFolderID: CoreBoard.homeFolder, label: "Invalid")) { error in
            XCTAssertEqual(error as? PersonalVocabularyStore.StoreError, .coreFolderNotAllowed)
        }

        // Create inside fringe folder
        let fruit = try store.addSubfolder(parentFolderID: "food-and-drink", label: "Fruit")
        XCTAssertEqual(store.subfolders(inFolder: "food-and-drink").map(\.label), ["Fruit"])

        // Cannot nest subfolder inside subfolder (1 level max)
        XCTAssertThrowsError(try store.addSubfolder(parentFolderID: fruit.id, label: "Berries")) { error in
            XCTAssertEqual(error as? PersonalVocabularyStore.StoreError, .nestedSubfolderNotAllowed)
        }

        // Rename subfolder
        try store.renameSubfolder(id: fruit.id, newLabel: "Fresh Fruit", newSpoken: "fresh fruit")
        XCTAssertEqual(store.subfolder(id: fruit.id)?.label, "Fresh Fruit")
        XCTAssertEqual(store.subfolder(id: fruit.id)?.spoken, "fresh fruit")

        // Add word into subfolder and hide it
        let mango = try store.addWord(folderID: fruit.id, label: "Mango")
        try store.setHidden(true, for: mango.id)
        XCTAssertTrue(store.isHidden(mango.id))
        XCTAssertEqual(store.words(inFolder: fruit.id).count, 1)

        // Delete subfolder cascades removal of its personal words & hidden IDs
        try store.removeSubfolder(id: fruit.id)
        XCTAssertTrue(store.subfolders.isEmpty)
        XCTAssertTrue(store.personalWords.isEmpty)
        XCTAssertFalse(store.isHidden(mango.id))
    }

    @MainActor
    func testSubfolderNavigationAndOfflineSearch() throws {
        let defaults = UserDefaults(suiteName: "test.subfolders.\(UUID().uuidString)")!
        let settings = AppSettings(defaults: defaults)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let personal = PersonalVocabularyStore(fileURL: dir.appendingPathComponent("personal.json"))
        let photos = CustomPhotoStore(directory: dir.appendingPathComponent("photos"))
        let vocab = try VocabularyData.loadBundled()

        let fruit = try personal.addSubfolder(parentFolderID: "food-and-drink", label: "Fruit")
        let mango = try personal.addWord(folderID: fruit.id, label: "Mango")
        let kiwi = try personal.addWord(folderID: fruit.id, label: "Kiwifruit")
        try personal.setHidden(true, for: kiwi.id)

        let model = BoardViewModel(data: vocab, settings: settings, photos: photos, personalVocabulary: personal, speaker: SpySpeaker())

        // Navigation: Home -> Subfolder -> Back (parent folder) -> Back (Home), and direct Home
        model.openSubfolder(fruit)
        XCTAssertEqual(model.activeFolderID, "food-and-drink")
        XCTAssertEqual(model.activeSubfolderID, fruit.id)

        model.navigateUp()
        XCTAssertEqual(model.activeFolderID, "food-and-drink")
        XCTAssertNil(model.activeSubfolderID)

        model.openSubfolder(fruit)
        model.returnHome()
        XCTAssertNil(model.activeFolderID)
        XCTAssertNil(model.activeSubfolderID)

        // Offline Search finds visible subfolder words with breadcrumb and skips hidden ones
        let hits = model.searchWords(matching: "Mango")
        XCTAssertEqual(hits.count, 1)
        XCTAssertEqual(hits.first?.id, mango.id)
        XCTAssertEqual(hits.first?.locationLabel, "Food and drink › Fruit")
        XCTAssertTrue(model.hasExactVisibleMatch(for: "mango"))

        XCTAssertTrue(model.searchWords(matching: "Kiwifruit").isEmpty)

        // Hiding the subfolder hides its words from Search too
        try personal.setHidden(true, for: fruit.id)
        XCTAssertTrue(model.searchWords(matching: "Mango").isEmpty)
    }

    @MainActor
    func testBackupRoundTripAndBackwardCompatibilityForThemesAndSubfolders() throws {
        let dir1 = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let dir2 = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let s1 = AppSettings(defaults: UserDefaults(suiteName: "test.b1.\(UUID().uuidString)")!)
        let p1 = PersonalVocabularyStore(fileURL: dir1.appendingPathComponent("personal.json"))
        let ph1 = CustomPhotoStore(directory: dir1.appendingPathComponent("photos"))

        s1.appearanceMode = .dark
        s1.highContrastEnabled = true
        let fruit = try p1.addSubfolder(parentFolderID: "food-and-drink", label: "Fruit")
        try p1.addWord(folderID: fruit.id, label: "Mango")

        let backup = BackupService.createBackup(settings: s1, personalVocabulary: p1, photos: ph1)
        let encoded = try BackupService.encode(backup)
        let decoded = try BackupService.decode(encoded)

        let s2 = AppSettings(defaults: UserDefaults(suiteName: "test.b2.\(UUID().uuidString)")!)
        let p2 = PersonalVocabularyStore(fileURL: dir2.appendingPathComponent("personal.json"))
        let ph2 = CustomPhotoStore(directory: dir2.appendingPathComponent("photos"))
        try BackupService.restore(decoded, to: s2, personalVocabulary: p2, photos: ph2)

        XCTAssertEqual(s2.appearanceMode, .dark)
        XCTAssertTrue(s2.highContrastEnabled)
        XCTAssertEqual(p2.subfolders.map(\.label), ["Fruit"])
        XCTAssertEqual(p2.words(inFolder: fruit.id).map(\.label), ["Mango"])

        // Older backup JSON without appearanceMode, highContrastEnabled, or subfolders decodes with safe defaults
        var dict = try XCTUnwrap(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        dict.removeValue(forKey: "appearanceMode")
        dict.removeValue(forKey: "highContrastEnabled")
        dict.removeValue(forKey: "subfolders")
        let legacyData = try JSONSerialization.data(withJSONObject: dict)
        let legacyDecoded = try BackupService.decode(legacyData)
        XCTAssertEqual(legacyDecoded.appearanceMode, .system)
        XCTAssertFalse(legacyDecoded.highContrastEnabled)
        XCTAssertTrue(legacyDecoded.subfolders.isEmpty)
    }
}

private final class SpySpeaker: Speaking {
    var spoken: [String] = []
    var kinds: [SpeechKind] = []
    var isSpeakingMessage = false

    func configure(voiceIdentifier: String?, rate: Float, pitch: Float) {}
    func speak(_ text: String, kind: SpeechKind) {
        spoken.append(text)
        kinds.append(kind)
    }
    func speakPreview(_ text: String, voiceIdentifier: String?, rate: Float, pitch: Float) {}
    func stop() {}
}
