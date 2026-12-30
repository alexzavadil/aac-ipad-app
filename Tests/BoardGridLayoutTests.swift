import SwiftUI
import XCTest
@testable import SCTalk

/// iPad test feedback, 30 Dec 2026: fixed 8x8 home-board geometry and no scrolling on iPad 9th gen.
final class BoardGridLayoutTests: XCTestCase {
    private let gaps: CGFloat = 8 * 7

    func testCellsShareTheAvailableSpaceEvenly() {
        let layout = BoardGridLayout(available: CGSize(width: 1064, height: 580))
        XCTAssertEqual(layout.cellWidth, (1064 - gaps) / 8, accuracy: 0.001)
        XCTAssertEqual(layout.cellHeight, (580 - gaps) / 8, accuracy: 0.001)
        XCTAssertFalse(layout.needsScrolling)
    }

    func testTooSmallAreaKeepsSixtyPointCellsAndScrolls() {
        let layout = BoardGridLayout(available: CGSize(width: 1064, height: 480))
        XCTAssertEqual(layout.cellHeight, BoardMetrics.minTargetSize)
        XCTAssertTrue(layout.needsScrolling)
    }

    /// Estimated grid area on iPad 9th generation (10.2-inch, 1080 x 810 pt landscape, 810 x 1080 pt portrait):
    /// minus 20 pt status bar, about 50 pt navigation bar, 8 pt outer padding, the message row (about 76 pt),
    /// the Home + folder bar (about 60 pt) and two 8 pt gaps. Settings now sits in the top row.
    func testEightByEightFitsWithoutScrollingOnIPadNinthGeneration() {
        let landscape = BoardGridLayout(available: CGSize(width: 1080 - 16, height: 810 - 20 - 50 - 8 - 76 - 60 - 16))
        XCTAssertFalse(landscape.needsScrolling)
        XCTAssertGreaterThanOrEqual(landscape.cellHeight, BoardMetrics.minTargetSize)
        XCTAssertGreaterThanOrEqual(landscape.cellWidth, BoardMetrics.minTargetSize)

        let portrait = BoardGridLayout(available: CGSize(width: 810 - 16, height: 1080 - 20 - 50 - 8 - 76 - 60 - 16))
        XCTAssertFalse(portrait.needsScrolling)
        XCTAssertGreaterThanOrEqual(portrait.cellHeight, BoardMetrics.minTargetSize)
        XCTAssertGreaterThanOrEqual(portrait.cellWidth, BoardMetrics.minTargetSize)
    }

    func testHomeBoardAlwaysUsesTheFullEightByEightGeometry() {
        XCTAssertEqual(BoardMetrics.fullBoardSize, 8)
        XCTAssertEqual(GridPreset.allCases.map(\.size).max(), BoardMetrics.fullBoardSize)
    }
}
