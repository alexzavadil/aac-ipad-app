import XCTest
@testable import SCTalk

final class FakeSpeaker: Speaking {
    private(set) var spoken: [String] = []
    func speak(_ text: String) { spoken.append(text) }
    func stop() {}
}

final class VocabularyTests: XCTestCase {
    private var bundle: Bundle { Bundle(for: SpeechService.self) }

    func testBundledVocabularyLoadsAndIsValid() throws {
        let vocabulary = try Vocabulary.loadBundled(from: bundle)
        XCTAssertEqual(vocabulary.rows, 6)
        XCTAssertEqual(vocabulary.columns, 6)
        XCTAssertFalse(vocabulary.items.isEmpty)
        XCTAssertEqual(vocabulary.validationErrors(), [])
    }

    func testDuplicatePositionIsRejected() {
        let json = """
        {"version":1,"rows":2,"columns":2,"items":[
          {"id":"a","word":"a","label":"a","symbol":null,"row":0,"col":0},
          {"id":"b","word":"b","label":"b","symbol":null,"row":0,"col":0}]}
        """
        XCTAssertThrowsError(try Vocabulary.decode(from: Data(json.utf8)))
    }

    func testOutOfRangePositionIsRejected() {
        let json = """
        {"version":1,"rows":2,"columns":2,"items":[
          {"id":"a","word":"a","label":"a","symbol":null,"row":2,"col":0}]}
        """
        XCTAssertThrowsError(try Vocabulary.decode(from: Data(json.utf8)))
    }

    func testMinimumTargetSizeIsAtLeast60() {
        XCTAssertGreaterThanOrEqual(BoardMetrics.minTargetSize, 60)
    }

    func testItemLookupByPosition() throws {
        let vocabulary = try Vocabulary.loadBundled(from: bundle)
        XCTAssertNotNil(vocabulary.item(row: 0, col: 0))
        XCTAssertNil(vocabulary.item(row: 5, col: 5))
    }

    @MainActor
    func testTappingAButtonSpeaksItsWord() throws {
        let speaker = FakeSpeaker()
        let model = BoardViewModel(speaker: speaker, bundle: bundle)
        let item = try XCTUnwrap(model.vocabulary.item(row: 0, col: 2))
        model.tap(item)
        XCTAssertEqual(speaker.spoken, [item.word])
        XCTAssertFalse(model.loadFailed)
    }

    func testPreferredLanguageIsAustralianEnglish() {
        XCTAssertEqual(SpeechService.preferredLanguage, "en-AU")
    }
}
