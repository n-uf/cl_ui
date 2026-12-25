// The tokens: values other code compares against, and the rules of the scales.

import AppKit
import CLUIAudit
import CLUITokens
import XCTest

final class TokenTests: XCTestCase {
    /// Without Increased Contrast too: every ink of words, on the worst of what it is printed on (WCAG AA).
    @MainActor func testEveryInkOfWordsReachesAAOnEveryFace() {
        for f in Face.allCases { XCTAssertEqual(Audits.wordContrast(f), []) }
    }

    func testTheSolidInkIsBlackOrWhiteWhicheverReadsBest() {
        XCTAssertEqual(TokenColor.solidInk(on: .white), .black)
        XCTAssertEqual(TokenColor.solidInk(on: .black), .white)
        // the accent palette's indigos and purples: white falls short of 4.5:1 on each, black does not
        for fill in [TokenColor.hex(0x6366f1), .hex(0x8b5cf6), .hex(0xa855f7)] {
            XCTAssertEqual(TokenColor.solidInk(on: fill), .black, "\(fill)")
            XCTAssertGreaterThanOrEqual(TokenColor.black.contrast(on: fill), 4.5, "\(fill)")
            XCTAssertLessThan(TokenColor.white.contrast(on: fill), 4.5, "\(fill)")
        }
        // and the deep ones take white
        for fill in [TokenColor.hex(0x4f46e5), .hex(0x6d28d9), .hex(0x3f3f46)] { XCTAssertEqual(TokenColor.solidInk(on: fill), .white, "\(fill)") }
        // whatever the fill, the ink picked is at 4.5:1 or more
        let steps = stride(from: UInt32(0), through: 255, by: 15)
        for r in steps { for g in steps { for b in steps {
            let fill = TokenColor.hex(r << 16 | g << 8 | b)
            XCTAssertGreaterThanOrEqual(TokenColor.solidInk(on: fill).contrast(on: fill), 4.5, "\(fill)")
        } } }
    }

    func testLevelColoursAreTheOnesTheAppsDrawWith() {
        XCTAssertEqual(LevelInk.green, NSColor(srgbRed: 0x22/255, green: 0xc5/255, blue: 0x5e/255, alpha: 1))
        XCTAssertEqual(LevelInk.crimson, NSColor(displayP3Red: 0xeb/255, green: 0x44/255, blue: 0x5b/255, alpha: 1))
        XCTAssertEqual(LevelPalette.nsColor(.green, role: .tile), NSColor(srgbRed: 0x16/255, green: 0xa3/255, blue: 0x4a/255, alpha: 1))
        XCTAssertEqual(LevelPalette.nsColor(.crimson, role: .tile), NSColor(displayP3Red: 0xd6/255, green: 0x30/255, blue: 0x4f/255, alpha: 1))
        for t in LevelTone.allCases { XCTAssertEqual(LevelInk.color(t), LevelPalette.nsColor(t)) }
    }

    func testContrastIsWCAGs() {
        XCTAssertEqual(TokenColor.white.contrast(on: .black), 21, accuracy: 0.001)
        XCTAssertEqual(TokenColor.hex(0x767676).contrast(on: .white), 4.54, accuracy: 0.01)
        XCTAssertEqual(TokenColor.white(0.5).over(.black).red, 0.5, accuracy: 0.001)
        // Display P3 as AppKit converts it
        let ours = TokenColor.p3(0xeb445b).inSRGB, apples = TokenColor(LevelInk.crimson)
        XCTAssertEqual(ours.luminance, apples.luminance, accuracy: 0.01)
    }

    func testReduceMotionStopsEveryMovement() {
        for m in MotionScale.allCases {
            XCTAssertNil(MotionScale.animation(m, reduceMotion: true))
            XCTAssertNotNil(MotionScale.animation(m, reduceMotion: false))
        }
    }

    func testTypeGrowsWithinItsBounds() {
        for t in TypeScale.allCases {
            XCTAssertEqual(t.scaled(by: 1), t.size)
            XCTAssertEqual(t.scaled(by: 10), t.most)
            XCTAssertEqual(t.scaled(by: 0.1), t.least)
            XCTAssertGreaterThanOrEqual(t.least, 9)
        }
        XCTAssertEqual(SpaceScale.all, [2, 4, 6, 10, 14, 20])
        XCTAssertEqual(RadiusScale.all, RadiusScale.all.sorted())
    }

    func testStripesCoverHalfAndRunAt45Degrees() throws {
        let spec = HatchSpec.stale(light: false), n = 80
        let ctx = try XCTUnwrap(CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        spec.fill(CGPath(rect: CGRect(x: 0, y: 0, width: n, height: n), transform: nil), in: ctx)
        let px = try XCTUnwrap(ctx.data).bindMemory(to: UInt8.self, capacity: n * n * 4)
        func red(_ x: Int, _ y: Int) -> Int { Int(px[(y * n + x) * 4]) }
        var sum = 0
        for y in 0..<n { for x in 0..<n { sum += red(x, y) } }
        XCTAssertEqual(Double(sum) / Double(n * n), Double(0xa3 + 0x5e) / 2, accuracy: 2)   // (as much stripe as ground, soft edges and all)
        // memory's rows go down the picture: one row down is one step back along a 45° stripe
        for (x, y) in [(20, 20), (33, 41), (50, 12)] { XCTAssertEqual(red(x, y), red(x - 5, y + 5), accuracy: 3); XCTAssertEqual(red(x, y), red(x + 8, y), accuracy: 3) }
        // outside its shape it draws nothing
        ctx.clear(CGRect(x: 0, y: 0, width: n, height: n))
        spec.fill(CGPath(ellipseIn: CGRect(x: 20, y: 20, width: 40, height: 40), transform: nil), in: ctx)
        XCTAssertEqual(px[3], 0)
    }

    /// Every view holds a copy: a theme with its tokens inline made the library's code five times larger.
    func testAFaceIsSmallToCopyAndACopyIsItsOwn() {
        XCTAssertLessThanOrEqual(MemoryLayout<FaceTheme>.size, 32)
        var t = FaceTheme.of(.std)
        t.ink.text = .hex(0x123456)
        t.moduleRadius = 3
        XCTAssertNotEqual(t, .std)
        XCTAssertEqual(FaceTheme.of(.std).ink.text, .hex(0xececee))
        XCTAssertEqual(FaceTheme.of(.std).moduleRadius, 10)
    }

    func testOnlyIncreasedContrastChangesAFace() {
        for f in Face.allCases {
            XCTAssertEqual(FaceTheme.of(f), f.theme)
            XCTAssertNotEqual(FaceTheme.of(f), FaceTheme.of(f, highContrast: true))
        }
    }
}
