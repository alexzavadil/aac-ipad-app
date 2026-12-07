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

    func testDefaultGridIs6x6() throws {
        XCTAssertEqual(GridPreset.default, .grid6x6)
        XCTAssertEqual(GridPreset.default.size, 6)
        XCTAssertEqual(try loadData().board.defaultPreset, .grid6x6)
    }

    func testHomeBoardHasExactlyThe36UniversalCoreWords() throws {
        let board = try loadData().board
        let labels = board.visibleItems(in: .grid6x6).map(\.label)
        XCTAssertEqual(labels.count, 36)
        XCTAssertEqual(Set(labels), Set(Self.universalCoreWords))
    }

    func testEveryDefaultCellIsFilledAndEachWordHasASeat() throws {
        let board = try loadData().board
        for row in 0..<6 {
            for column in 0..<6 {
                XCTAssertNotNil(board.item(row: row, column: column, in: .grid6x6),
                                "Empty seat at \(row),\(column)")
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

    func testCoreSymbolCoverageHasNotRegressed() throws {
        let board = try loadData().board
        let withSymbol = board.items.filter { $0.symbol != nil }.count
        XCTAssertGreaterThanOrEqual(withSymbol, 24)  // see docs/symbol-gaps.md
        XCTAssertEqual(board.items.filter { $0.source == .text }.count, 12)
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

    func testOpenMojiFillsTheAgreedGaps() throws {
        let map = try SymbolMap.loadBundled()
        let expected = ["stop", "yes", "no", "goodbye", "hurts", "sorry", "tired", "sick", "ipad", "friend",
                        "finished", "book", "toy", "hand"]
        for id in expected {
            XCTAssertEqual(map.mappings[id]?.source, .openmoji, id)
        }
        // Pronouns and the remaining social words stay styled text-only.
        for id in ["i", "you", "he", "she", "it", "that", "like", "not", "do", "can", "here", "different",
                   "please", "thank-you"] {
            XCTAssertEqual(map.mappings[id]?.source, .text, id)
        }
    }

    func testTextOnlySourceIsRejectedIfASymbolIsPresent() throws {
        let bad = BoardItem(id: "a", label: "a", spoken: "a", symbol: "mulberry/a", source: .text,
                            colour: "verb", row: 0, column: 0, visibleFrom: .grid6x6, folder: "home")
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

    func testEightByEightKeepsAllSixBySixSeatsAndLeavesTheRestFree() throws {
        let board = try loadData().board
        XCTAssertEqual(board.visibleItems(in: .grid8x8).count, 36)
        XCTAssertNil(board.item(row: 7, column: 7, in: .grid8x8))
        XCTAssertNil(board.item(row: 0, column: 5, in: .grid4x4)) // masked in 4x4
        XCTAssertNotNil(board.item(row: 0, column: 5, in: .grid6x6))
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

    func testFringeListHasAboutEightFolders() throws {
        let fringe = try loadData().fringe
        XCTAssertEqual(fringe.folders.count, 8)
        XCTAssertTrue(fringe.folders.allSatisfy { !$0.words.isEmpty })
    }

    // Validation catches bad data, so the JSON can be edited safely.

    private func makeData(items: [BoardItem]) throws -> VocabularyData {
        let real = try loadData()
        let board = CoreBoard(schemaVersion: 1, status: nil, id: "t", defaultPreset: .grid6x6, items: items)
        return VocabularyData(board: board, fringe: real.fringe, colours: real.colours)
    }

    private func item(_ id: String, row: Int, column: Int, from: GridPreset = .grid6x6,
                      colour: String = "verb", spoken: String? = nil) -> BoardItem {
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
        {"id":"want","label":"want","spoken":"want","symbol":"mulberry/want","source":"mulberry","colour":"verb",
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
