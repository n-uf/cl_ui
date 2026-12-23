// The parts with a rule of their own: the flow layout, the feed, the meter's numbers, and movement in SwiftUI's terms.

import Combine
@testable import CLUI
import SwiftUI
import XCTest

@MainActor final class PartTests: XCTestCase {
    private func box(_ w: CGFloat, _ h: CGFloat = 10) -> CGSize { CGSize(width: w, height: h) }

    func testTheFlowBreaksWhereTheWidthRunsOut() {
        let f = WrapFlowLayout(spacing: 5)
        XCTAssertEqual(f.lines([box(40), box(40), box(40)], width: 85).map(\.items), [[0, 1], [2]])
        XCTAssertEqual(f.lines([box(40), box(40), box(40)], width: 84).map(\.items), [[0], [1], [2]])
        XCTAssertEqual(f.lines([box(200), box(10)], width: 50).map(\.items), [[0], [1]])
        XCTAssertEqual(f.lines([], width: 50), [])
        // what an item spills counts for where the line breaks, not for its width
        let spilled = f.lines([box(40), box(40)], spills: [0, 30], width: 85)
        XCTAssertEqual(spilled.map(\.items), [[0], [1]])
        XCTAssertEqual(spilled[1].width, 40); XCTAssertEqual(spilled[1].reach, 70)
        XCTAssertEqual(WrapFlowLayout(spacing: 5, firstOwnLine: true).lines([box(10), box(10), box(10)], width: 500).map(\.items), [[0], [1, 2]])
    }

    func testTheFlowKeepsEveryItemAndItsOrderAtAnyWidth() {
        let sizes: [CGSize] = (0..<30).map { (i: Int) -> CGSize in CGSize(width: 7 + (i * 37) % 60, height: 8 + i % 5) }
        let f = WrapFlowLayout(spacing: 4)
        // (from the widest item up: a wider one is first offered the width, and takes no more than that)
        for w in stride(from: CGFloat(66), through: 700, by: 13) {
            let ls: [WrapFlowLayout.Line] = f.lines(sizes, width: w)
            XCTAssertEqual(ls.flatMap(\.items), Array(0..<30))
            for l in ls where l.items.count > 1 { XCTAssertLessThanOrEqual(l.width, w + 0.01) }
            // given back the width it measured, it breaks where it did
            XCTAssertEqual(f.lines(sizes, width: max(ls.map(\.reach).max() ?? 0, 0)).map(\.items), ls.map(\.items))
        }
    }

    func testAFeedPublishesOnlyAChange() {
        let feed = Feed(1)
        var said = 0
        let c = feed.objectWillChange.sink { said += 1 }
        feed.value = 1; XCTAssertEqual(said, 0)
        feed.value = 2; XCTAssertEqual(said, 1); XCTAssertEqual(feed.value, 2)
        c.cancel()
    }

    func testAMeterNeverReadsAsNothingNorPastItsEnd() {
        func lit(_ p: Double?) -> Int { UsageMeterValue(name: "w", percent: p, tone: .green).lit(of: 12) }
        XCTAssertEqual([lit(nil), lit(0), lit(0.4), lit(50), lit(100), lit(140), lit(-3)], [0, 0, 1, 6, 12, 12, 0])
        XCTAssertEqual(UsageMeterValue(name: "Week", percent: 38, tone: .green, stale: true, elapsed: 31).spoken, "38%, old numbers, 31% of the window gone")
        XCTAssertEqual(ElapsedTick.x(0, in: 100), 0.75); XCTAssertEqual(ElapsedTick.x(100, in: 100), 99.25)
    }

    func testMovementFollowsReduceMotion() {
        XCTAssertNil(FaceTheme.std.animation(.quick, reduceMotion: true))
        XCTAssertNotNil(FaceTheme.std.animation(.quick, reduceMotion: false))
    }

    func testColoursGoToSwiftUIAndBack() {
        for t in LevelTone.allCases {
            let c = LevelPalette.color(t).inSRGB, back = TokenColor(LevelPalette.color(t).color)
            XCTAssertEqual(c.red, back.red, accuracy: 0.01); XCTAssertEqual(c.green, back.green, accuracy: 0.01); XCTAssertEqual(c.blue, back.blue, accuracy: 0.01)
        }
        var t = FaceTheme.std
        t.text = .hex(0x123456)
        XCTAssertEqual(t.ink.text.red, Double(0x12) / 255, accuracy: 0.002)
    }

    func testASecureFieldShowsDots() { XCTAssertEqual(WellField.dots("abc"), "•••") }

    func testTheStaleIconIsAPictureWithWords() {
        let i = StaleIcon.image(description: "Old numbers")
        XCTAssertFalse(i.isTemplate); XCTAssertEqual(i.accessibilityDescription, "Old numbers"); XCTAssertEqual(i.size, NSSize(width: 16, height: 16))
    }
}
