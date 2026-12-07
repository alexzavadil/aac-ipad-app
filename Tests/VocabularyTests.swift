import UIKit
import XCTest
@testable import SCTalk

/// US-01: core-word home board, loaded from bundled JSON.
final class VocabularyTests: XCTestCase {
    /// The 36 Project Core Universal Core words listed in the US-01 acceptance criteria.
    static let universalCoreWords = [
        "all", "can", "different", "do", "finished", "get", "go", "good", "he", "help", "here", "I",
        "in", "it", "like", "look", "make", "more", "not", "on", "open", "put", "same", "she", "some",
        "stop", "that", "turn", "up", "want", "what", "when", "where", "who", "why", "you",
    ]

    private func loadData() throws -> VocabularyData {
        try VocabularyData.loadBundled()
    }

    func testBundledDataLoadsAndValidates() throws {
        let data = try loadData()
        XCTAssertEqual(data.validationErrors(), [])
    }

    func testDefaultGridIs4x4() throws {
        XCTAssertEqual(GridPreset.default, .grid4x4)
        XCTAssertEqual(GridPreset.default.size, 4)
        XCTAssertEqual(try loadData().board.defaultPreset, .grid4x4)
    }

    /// The Clinical Advisor's layout, exactly. Rows top to bottom, columns left to right (8x8).
    /// The top-left 4x4 is the 4x4 preset and the top-left 6x6 is the 6x6 preset.
    static let advisorLayout: [[String]] = [
        ["I", "want", "stop", "not", "good", "who", "yes", "and"],
        ["you", "go", "do", "more", "same", "where", "no", "because"],
        ["it", "like", "look", "here", "different", "when", "please", "to"],
        ["that", "help", "finished", "what", "in", "why", "thank you", "for"],
        ["he", "get", "put", "some", "on", "can", "sorry", "with"],
        ["she", "make", "turn", "all", "up", "open", "hello", "this"],
        ["me", "come", "need", "is", "out", "now", "goodbye", "they"],
        ["my", "see", "play", "have", "off", "then", "maybe", "we"],
    ]

    func testEveryWordSitsInItsExactSeatInTheEightByEightLayout() throws {
        let board = try loadData().board
        for (row, words) in Self.advisorLayout.enumerated() {
            for (column, word) in words.enumerated() {
                XCTAssertEqual(board.item(row: row, column: column, in: .grid8x8)?.label, word,
                               "Wrong word at row \(row + 1), column \(column + 1)")
            }
        }
    }

    func testSixBySixAndFourByFourAreTheTopLeftOfTheSameLayout() throws {
        let board = try loadData().board
        for size in [4, 6] {
            let preset: GridPreset = size == 4 ? .grid4x4 : .grid6x6
            for row in 0..<size {
                for column in 0..<size {
                    XCTAssertEqual(board.item(row: row, column: column, in: preset)?.label,
                                   Self.advisorLayout[row][column], "\(size)x\(size) at \(row + 1),\(column + 1)")
                }
            }
        }
    }

    func testFirstSixRowsAndColumnsAreTheSpecifiedThirtySix() throws {
        let expected = [
            ["I", "want", "stop", "not", "good", "who"], ["you", "go", "do", "more", "same", "where"],
            ["it", "like", "look", "here", "different", "when"], ["that", "help", "finished", "what", "in", "why"],
            ["he", "get", "put", "some", "on", "can"], ["she", "make", "turn", "all", "up", "open"],
        ]
        for row in 0..<6 {
            XCTAssertEqual(Array(Self.advisorLayout[row].prefix(6)), expected[row])
        }
    }

    func testVisibleFromMatchesTheSmallestGridThatContainsTheSeat() throws {
        for item in try loadData().board.items {
            let need = max(item.row, item.column) + 1
            let expected: GridPreset = need <= 4 ? .grid4x4 : (need <= 6 ? .grid6x6 : .grid8x8)
            XCTAssertEqual(item.visibleFrom, expected, item.id)
        }
    }

    func testPresetsShowSixteenThirtySixAndSixtyFourWords() throws {
        let board = try loadData().board
        XCTAssertEqual(board.visibleItems(in: .grid4x4).count, 16)
        XCTAssertEqual(board.visibleItems(in: .grid6x6).count, 36)
        XCTAssertEqual(board.visibleItems(in: .grid8x8).count, 64)
    }

    func testHomeBoardHasExactlyThe36UniversalCoreWords() throws {
        let board = try loadData().board
        let labels = board.visibleItems(in: .grid6x6).map(\.label)
        XCTAssertEqual(labels.count, 36)
        XCTAssertEqual(Set(labels), Set(Self.universalCoreWords))
    }

    func testEverySeatIsFilledInEveryPreset() throws {
        let board = try loadData().board
        for preset in GridPreset.allCases {
            for row in 0..<preset.size {
                for column in 0..<preset.size {
                    XCTAssertNotNil(board.item(row: row, column: column, in: preset),
                                    "Empty seat at \(row),\(column) in \(preset.rawValue)")
                }
            }
        }
    }

    func testEveryCellHasLabelAndSpokenText() throws {
        for item in try loadData().board.items {
            XCTAssertFalse(item.label.isEmpty)
            XCTAssertFalse(item.spoken.isEmpty)
        }
    }

    // Symbols (Mulberry, CC BY-SA 4.0): symbol-map.json is the source of truth.

    func testSymbolMapCoversEveryCoreAndFringeWord() throws {
        let data = try loadData()
        let map = try SymbolMap.loadBundled()
        XCTAssertEqual(map.validationErrors(), [])
        XCTAssertEqual(map.sources["mulberry"]?.licence, "CC BY-SA 4.0")
        XCTAssertEqual(map.sources["openmoji"]?.licence, "CC BY-SA 4.0")
        XCTAssertTrue(map.sources["mulberry"]?.credit.contains("Mulberry Symbols by Steve Lee") == true)
        XCTAssertTrue(map.sources["openmoji"]?.credit.contains("All emojis designed by OpenMoji") == true)
        let ids = data.board.items.map(\.id) + data.fringe.folders.flatMap { $0.words.map(\.id) }
        XCTAssertEqual(Set(map.mappings.keys), Set(ids))
        XCTAssertEqual(ids.count, Set(ids).count, "Word ids must be unique across core and fringe")
    }

    func testVocabularySymbolNamesAndSourcesMatchTheSymbolMap() throws {
        let data = try loadData()
        let map = try SymbolMap.loadBundled()
        for item in data.board.items {
            let mapping = try XCTUnwrap(map.mappings[item.id], item.id)
            XCTAssertEqual(item.symbol, mapping.asset, item.id)
            XCTAssertEqual(item.source, mapping.source, item.id)
        }
        for word in data.fringe.folders.flatMap(\.words) {
            let mapping = try XCTUnwrap(map.mappings[word.id], word.id)
            XCTAssertEqual(word.symbol, mapping.asset, word.id)
            XCTAssertEqual(word.source, mapping.source, word.id)
        }
    }

    func testEverySymbolNamedInTheVocabularyIsBundled() throws {
        let data = try loadData()
        let names = data.board.items.compactMap(\.symbol) + data.fringe.folders.flatMap(\.words).compactMap(\.symbol)
        XCTAssertFalse(names.isEmpty)
        for name in names {
            XCTAssertNotNil(UIImage(named: name, in: Bundle.app, compatibleWith: nil), "Missing asset \(name)")
        }
    }

    /// The 36-word home board audit (docs/symbol-gaps.md): no OpenMoji, Mulberry only for good or exact matches.
    static let coreWithMulberry: Set<String> = [
        "want", "go", "get", "help", "look", "make", "put", "turn", "open", "more", "good", "same", "some",
        "in", "on", "up", "what", "where", "when", "who", "why",
    ]

    func testHomeBoardAuditMulberryWhereGoodAndStyledTextElsewhere() throws {
        let board = try loadData().board
        let core = board.visibleItems(in: .grid6x6)
        XCTAssertEqual(core.count, 36)
        for item in core {
            let expected: SymbolSource = Self.coreWithMulberry.contains(item.label) ? .mulberry : .text
            XCTAssertEqual(item.source, expected, item.label)
        }
        XCTAssertEqual(core.filter { $0.source == .mulberry }.count, 21)
        XCTAssertEqual(core.filter { $0.source == .text }.count, 15)
    }

    func testNoOpenMojiOnTheHomeBoardCore36() throws {
        let board = try loadData().board
        XCTAssertTrue(board.visibleItems(in: .grid6x6).allSatisfy { $0.source != .openmoji })
    }

    func testMisleadingMatchesAreNotUsedOnTheHomeBoard() throws {
        let board = try loadData().board
        // "I" must not be the letter I, "can" must not be a tin can or can opener, and so on.
        for label in ["I", "can", "all", "stop", "finished", "it", "he", "she", "you"] {
            let item = try XCTUnwrap(board.items.first { $0.label == label }, label)
            XCTAssertEqual(item.source, .text, label)
            XCTAssertNil(item.symbol, label)
        }
    }

    func testEightByEightExtrasMayUseOpenMojiButOnlyThoseFive() throws {
        let board = try loadData().board
        let openmoji = board.items.filter { $0.source == .openmoji }.map(\.label)
        XCTAssertEqual(Set(openmoji), ["yes", "no", "sorry", "goodbye"])
    }

    func testEveryMappingSourceIsConsistent() throws {
        let known: Set<SymbolSource> = [.mulberry, .openmoji, .text]
        for (id, mapping) in try SymbolMap.loadBundled().mappings {
            XCTAssertTrue(known.contains(mapping.source), id)
            XCTAssertEqual(mapping.asset == nil, mapping.source == .text, id)
            XCTAssertEqual(mapping.quality == "none", mapping.source == .text, id)
            if mapping.source == .mulberry {
                XCTAssertTrue(mapping.asset?.hasPrefix("mulberry/") == true, id)
            }
            if mapping.source == .openmoji {
                XCTAssertTrue(mapping.asset?.hasPrefix("openmoji/") == true, id)
            }
        }
    }

    func testFringeUsesOpenMojiForFeelingsAndTextForTheRest() throws {
        let map = try SymbolMap.loadBundled()
        for id in ["happy", "sad", "angry", "scared", "tired", "sick", "hurts", "ipad", "friend", "book", "hand"] {
            XCTAssertEqual(map.mappings[id]?.source, .openmoji, id)
        }
        for id in ["mum", "dad", "eat", "drink", "water", "school", "dog"] {
            XCTAssertEqual(map.mappings[id]?.source, .mulberry, id)
        }
    }

    func testTextOnlySourceIsRejectedIfASymbolIsPresent() throws {
        let bad = BoardItem(id: "a", label: "a", spoken: "a", symbol: "mulberry/a", source: .text,
                            colour: "green", row: 0, column: 0, visibleFrom: .grid6x6, folder: "home")
        XCTAssertFalse(try makeData(items: [bad]).validationErrors().isEmpty)
    }

    // Stable positions: masking, never moving.

    func testSmallerGridsHideCellsWithoutMovingThem() throws {
        let board = try loadData().board
        let small = board.visibleItems(in: .grid4x4)
        XCTAssertEqual(small.count, 16)
        for item in small {
            XCTAssertLessThan(item.row, 4)
            XCTAssertLessThan(item.column, 4)
            // The same word is in the same seat in every larger preset.
            for preset in [GridPreset.grid6x6, .grid8x8] {
                XCTAssertEqual(board.item(row: item.row, column: item.column, in: preset)?.id, item.id)
            }
        }
    }

    func testEveryWordKeepsItsSeatAcrossAllPresetsThatShowIt() throws {
        let board = try loadData().board
        for preset in GridPreset.allCases {
            for item in board.visibleItems(in: preset) {
                let full = board.items.first { $0.id == item.id }
                XCTAssertEqual(full?.row, item.row)
                XCTAssertEqual(full?.column, item.column)
                XCTAssertEqual(board.item(row: item.row, column: item.column, in: .grid8x8)?.id, item.id)
            }
        }
    }

    func testMaskedSeatsAreEmptyNotRearranged() throws {
        let board = try loadData().board
        XCTAssertNil(board.item(row: 0, column: 5, in: .grid4x4)) // "who" is masked in 4x4 ...
        XCTAssertEqual(board.item(row: 0, column: 5, in: .grid6x6)?.label, "who") // ... and back in the same seat
        XCTAssertNil(board.item(row: 7, column: 7, in: .grid6x6))
        XCTAssertEqual(board.item(row: 7, column: 7, in: .grid8x8)?.label, "we")
    }

    // Colours: modified Fitzgerald, near-black text, WCAG AA.

    static let advisorColours: [String: String] = [
        "yellow": "#F6E59B", "green": "#C5E6C9", "orange": "#F8D0A8", "blue": "#C5D9F2",
        "pink": "#F5C6D4", "purple": "#D9C8EC", "grey": "#D8D8D8", "red": "#F5B7B1",
    ]

    func testColourMapIsTheAdvisorsEightColoursWithNearBlackText() throws {
        let colours = try loadData().colours
        XCTAssertEqual(colours.textHex, "#1A1A1A")
        XCTAssertEqual(colours.categories.mapValues(\.hex), Self.advisorColours)
    }

    func testEveryColourMeetsWCAGAAContrastWithTheTextColour() throws {
        let colours = try loadData().colours
        for key in colours.categories.keys {
            let ratio = try XCTUnwrap(colours.textContrast(on: key), key)
            XCTAssertGreaterThanOrEqual(ratio, 4.5, "\(key) has contrast \(ratio)")
        }
    }

    func testContrastRatioKnownValues() throws {
        let black = try XCTUnwrap(parseHexColour("#000000"))
        let white = try XCTUnwrap(parseHexColour("#FFFFFF"))
        XCTAssertEqual(contrastRatio(black, white), 21, accuracy: 0.01)
        XCTAssertEqual(contrastRatio(white, white), 1, accuracy: 0.001)
    }

    func testAdvisorColourAssignments() throws {
        let board = try loadData().board
        func colour(_ label: String) -> String? { board.items.first { $0.label == label }?.colour }
        for word in ["I", "you", "he", "she", "it", "that", "me", "my", "we", "they"] { XCTAssertEqual(colour(word), "yellow", word) }
        for word in ["want", "go", "like", "help", "get", "make", "stop", "do", "look", "finished", "put",
                     "turn", "open", "can", "come", "see", "need", "play", "is", "have"] { XCTAssertEqual(colour(word), "green", word) }
        for word in ["more", "good", "same", "different", "some", "all", "now", "then"] { XCTAssertEqual(colour(word), "blue", word) }
        for word in ["here", "in", "on", "up", "out", "off", "and", "because", "to", "for", "with", "this"] { XCTAssertEqual(colour(word), "grey", word) }
        for word in ["what", "where", "when", "who", "why"] { XCTAssertEqual(colour(word), "purple", word) }
        for word in ["yes", "please", "thank you", "sorry", "hello", "goodbye", "maybe"] { XCTAssertEqual(colour(word), "pink", word) }
        for word in ["not", "no"] { XCTAssertEqual(colour(word), "red", word) }
    }

    func testEverySeatedItemUsesAKnownColourCategory() throws {
        let data = try loadData()
        for item in data.board.items {
            XCTAssertNotNil(data.colours.categories[item.colour], item.id)
        }
        for category in data.colours.categories.values {
            XCTAssertNotNil(category.rgb, category.hex)
        }
    }

    // Fringe: the eight folders from the Clinical Advisor's CSV (docs/clinical/fringe-starter-list.csv).

    func testFringeHasTheEightAgreedFoldersAndNoChurchFolder() throws {
        let fringe = try loadData().fringe
        XCTAssertEqual(fringe.folders.map(\.label),
                       ["People", "Places", "Food and drink", "Feelings", "Activities", "School", "Home", "Body and health"])
        XCTAssertFalse(fringe.folders.contains { $0.label.lowercased().contains("church") })
    }

    func testFringeFolderSizesMatchTheCSV() throws {
        let fringe = try loadData().fringe
        XCTAssertEqual(fringe.folders.map { $0.words.count }, [24, 28, 39, 23, 31, 22, 30, 24])
        XCTAssertEqual(fringe.folders.flatMap(\.words).count, 221)
    }

    func testEveryFringeWordHasAColourAndSpeaksItsLabel() throws {
        for word in try loadData().fringe.folders.flatMap(\.words) {
            XCTAssertNotNil(word.colour, word.id)
            XCTAssertEqual(word.spoken, word.label, word.id)
        }
    }

    func testAllTwoHundredEightyFiveWordsHaveAMapping() throws {
        XCTAssertEqual(try SymbolMap.loadBundled().mappings.count, 285)
    }

    // Validation catches bad data, so the JSON can be edited safely.

    private func makeData(items: [BoardItem]) throws -> VocabularyData {
        let real = try loadData()
        let board = CoreBoard(schemaVersion: 1, status: nil, id: "t", defaultPreset: .grid6x6, items: items)
        return VocabularyData(board: board, fringe: real.fringe, colours: real.colours)
    }

    private func item(_ id: String, row: Int, column: Int, from: GridPreset = .grid6x6,
                      colour: String = "green", spoken: String? = nil) -> BoardItem {
        BoardItem(id: id, label: id, spoken: spoken ?? id, symbol: nil, source: .text, colour: colour,
                  row: row, column: column, visibleFrom: from, folder: "home")
    }

    func testDuplicateSeatIsRejected() throws {
        let data = try makeData(items: [item("a", row: 0, column: 0), item("b", row: 0, column: 0)])
        XCTAssertFalse(data.validationErrors().isEmpty)
    }

    func testCellVisibleFrom4x4MustSitInside4x4() throws {
        let data = try makeData(items: [item("a", row: 0, column: 5, from: .grid4x4)])
        XCTAssertFalse(data.validationErrors().isEmpty)
    }

    func testUnknownColourAndEmptySpokenTextAreRejected() throws {
        XCTAssertFalse(try makeData(items: [item("a", row: 0, column: 0, colour: "nope")]).validationErrors().isEmpty)
        XCTAssertFalse(try makeData(items: [item("a", row: 0, column: 0, spoken: " ")]).validationErrors().isEmpty)
    }

    func testMissingFileReportsNotFound() {
        XCTAssertThrowsError(try VocabularyData.loadBundled(from: Bundle(for: FakeSpeaker.self))) { error in
            guard case VocabularyData.LoadError.fileNotFound = error else {
                return XCTFail("Expected fileNotFound, got \(error)")
            }
        }
    }

    func testJSONMatchesTheSchemaShapeFromTheUserStory() throws {
        let json = """
        {"id":"want","label":"want","spoken":"want","symbol":"mulberry/want","source":"mulberry","colour":"green",
         "row":2,"column":3,"visibleFrom":"4x4","folder":"home"}
        """
        let decoded = try JSONDecoder().decode(BoardItem.self, from: Data(json.utf8))
        XCTAssertEqual(decoded.visibleFrom, .grid4x4)
        XCTAssertEqual(decoded.source, .mulberry)
        XCTAssertEqual(decoded.row, 2)
        XCTAssertEqual(decoded.column, 3)
    }

    // Definition of Done basics.

    func testMinimumTargetIs60Points() {
        XCTAssertGreaterThanOrEqual(BoardMetrics.minTargetSize, 60)
    }
}
