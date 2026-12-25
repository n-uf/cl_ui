// What only a drawn view shows: the focus ring, asked for and with a focus really had, and what lies behind a window or a panel.

import CLUI
import CLUIAudit
import SwiftUI
import XCTest

@MainActor final class RenderTests: XCTestCase {
    /// The picture of a stage, read by points from its top left.
    private struct Picture {
        let rep: NSBitmapImageRep
        let scale: CGFloat
        @MainActor init(_ s: Stage) throws {
            rep = try XCTUnwrap(NSBitmapImageRep(data: try XCTUnwrap(s.png())))
            scale = CGFloat(rep.pixelsWide) / s.host.bounds.width
        }
        func at(_ x: CGFloat, _ y: CGFloat) throws -> NSColor { try XCTUnwrap(rep.colorAt(x: Int(x * scale), y: Int(y * scale))) }
    }

    private func apart(_ p: NSColor, _ q: NSColor) -> CGFloat {
        abs(p.redComponent - q.redComponent) + abs(p.greenComponent - q.greenComponent) + abs(p.blueComponent - q.blueComponent)
    }

    // MARK: The focus ring

    /// How much the place of the ring, 2 pt outside the frame (and `room` further) halfway down each side, changed from one stage to the
    /// other: the least of the two sides. Nothing else is drawn there.
    private func ring(_ a: Stage, _ b: Stage, room: CGFloat = 0) throws -> CGFloat {
        let f = try XCTUnwrap(a.frames.first { $0.label == "[control]" }).frame.insetBy(dx: -room, dy: 0), p = try Picture(a), q = try Picture(b)
        return try [f.minX - 2, f.maxX + 1.5].map { x in apart(try p.at(x, f.midY), try q.at(x, f.midY)) }.min() ?? 0
    }

    private var field: some View { SField(placeholder: "Name", text: .constant("Sample"), width: 120).labelEdgeWatch("[control]").padding(12) }

    func testALineFieldShowsItsFocusAndStaysWhereItIs() throws {
        for f in Face.allCases { for hc in [false, true] {
            let idle = Stage(field, Variant(face: f, highContrast: hc, state: .idle, width: 200)), lit = Stage(field, Variant(face: f, highContrast: hc, state: .focused, width: 200))
            XCTAssertGreaterThan(try ring(idle, lit, room: 3), 0.5, "\(f), contrast \(hc)")
            XCTAssertEqual(idle.frames, lit.frames); XCTAssertEqual(lit.cut, [])
        } }
    }

    /// The field really has the focus: no state is asked for.
    func testALineFieldShowsTheKeyboardsFocus() throws {
        let without = Stage(field.controlState(nil), Variant(width: 200)), with = Stage(field.controlState(nil), Variant(width: 200))
        func find(_ v: NSView) -> NSTextField? { (v as? NSTextField) ?? v.subviews.lazy.compactMap(find).first }
        XCTAssertTrue(with.window.makeFirstResponder(try XCTUnwrap(find(with.host))))
        with.settle(0.4)
        XCTAssertGreaterThan(try ring(without, with, room: 3), 0.5)
        XCTAssertEqual(without.frames, with.frames)
    }

    private struct Holder: View {
        let has: Bool
        @FocusState private var focused: Bool
        var body: some View {
            TileKey(selected: false) { TileText(title: "Personal", sub: "signed in") }.labelEdgeWatch("[control]").padding(12)
                .focusable().focused($focused).onAppear { focused = has }
        }
    }

    /// A tile is a button's label and never has the focus itself: it shows the focus of what it is inside. (A plain focusable view stands
    /// in for the button, which takes the focus only while the person has keyboard navigation on.)
    func testATileShowsTheFocusOfWhatItIsInside() throws {
        let without = Stage(Holder(has: false).controlState(nil), Variant(width: 200)), with = Stage(Holder(has: true).controlState(nil), Variant(width: 200))
        without.settle(0.4); with.settle(0.4)
        XCTAssertGreaterThan(try ring(without, with), 0.5)
    }

    // MARK: A switch's key paints where it painted

    /// The box of every pixel a view paints at all (any alpha, its shadow too), in pixels of a canvas with room round the view.
    private func painted<V: View>(_ view: V) throws -> CGRect {
        let renderer = ImageRenderer(content: view.padding(20))
        renderer.scale = 2
        let image = try XCTUnwrap(renderer.cgImage)
        let w = image.width, h = image.height
        let ctx = try XCTUnwrap(CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                          space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        let px = try XCTUnwrap(ctx.data).bindMemory(to: UInt8.self, capacity: w * h * 4)
        var minX = w, minY = h, maxX = -1, maxY = -1
        for y in 0..<h { for x in 0..<w where px[(y * w + x) * 4 + 3] > 0 {
            minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
        } }
        XCTAssertGreaterThanOrEqual(maxX, 0, "nothing is painted")
        XCTAssertTrue(minX > 0 && minY > 0 && maxX < w - 1 && maxY < h - 1, "the paint runs off the canvas")
        return CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
    }

    /// Off, on, pressed, changing and failing: the key's outline, hard edge and shadow cover the same pixels in every one.
    func testASwitchPaintsTheSamePixelsInEveryState() throws {
        let states: [(String, Bool, SSwitch.Moment?, CLControlState)] = [
            ("off", false, nil, .idle), ("on", true, nil, .idle),
            ("off, pressed", false, nil, .pressed), ("on, pressed", true, nil, .pressed),
            ("turning on", true, .changing(to: true), .idle), ("turning off", false, .changing(to: false), .idle),
            ("failing, on", true, .failing, .idle), ("failing, off", false, .failing, .idle),
        ]
        for f in Face.allCases { for hc in [false, true] {
            // no words: what is painted is the key alone
            let boxes = try states.map { _, on, moment, state in
                try painted(SSwitch(isOn: .constant(on), on: "", off: "", moment: moment).controlState(state).face(f, highContrast: hc))
            }
            XCTAssertGreaterThanOrEqual(boxes[0].height, 44, "\(f), contrast \(hc): the key is 22 pt high")
            for (s, box) in zip(states, boxes) {
                XCTAssertEqual(box, boxes[0], "\(f), contrast \(hc): \(s.0) paints other pixels than off")
            }
        } }
    }

    /// A tile chosen or not: the same outline, hard edge and shadow, and the lit strip's glow stays inside them.
    func testATilePaintsTheSamePixelsChosenOrNot() throws {
        for f in Face.allCases { for hc in [false, true] {
            let boxes = try [false, true].map { on in
                try painted(TileKey(selected: on) { TileText(title: "Personal", sub: "signed in") }.controlState(.idle).face(f, highContrast: hc))
            }
            XCTAssertGreaterThanOrEqual(boxes[0].height, 84, "\(f), contrast \(hc): the tile is 42 pt high")
            XCTAssertEqual(boxes[1], boxes[0], "\(f), contrast \(hc): a chosen tile paints other pixels")
        } }
    }

    // MARK: The identity badge

    /// Every style, muted or not, fills the same square; the marker is painted over the corner, only to the right and down.
    func testABadgePaintsTheSameSquareInEveryStyle() throws {
        for f in Face.allCases { for hc in [false, true] {
            func box(_ style: IdentityBadgeStyle, on: Bool, pip: Bool) throws -> CGRect {
                try painted(Samples.badge(IdentityBadgeSpec(name: "Work", style: style, tint: .hex(0x6366f1), symbol: "globe", providerPip: pip ? Samples.pip : nil, enabled: on)).face(f, highContrast: hc))
            }
            for style in IdentityBadgeStyle.allCases { for on in [true, false] {
                XCTAssertEqual(try box(style, on: on, pip: false), CGRect(x: 40, y: 40, width: 40, height: 40), "\(f), contrast \(hc), \(style), on \(on)")
                // (5 pt further: the marker's reach and its halo; one pixel more may be the circle's soft edge)
                let marked = try box(style, on: on, pip: true)
                XCTAssertEqual(marked.origin, CGPoint(x: 40, y: 40)); XCTAssertEqual(marked.width, marked.height)
                XCTAssertTrue((50...51).contains(marked.width), "\(marked) in \(f), contrast \(hc), \(style), on \(on), marked")
            } }
        } }
    }

    /// What is drawn differs from style to style, with the marker, and muted; a screen reader hears whose it is and that it is off.
    func testABadgeShowsItsStyleItsMarkerAndThatItIsOff() throws {
        func picture(_ spec: IdentityBadgeSpec) throws -> Data { try XCTUnwrap(Stage(Samples.badge(spec).padding(10), Variant(width: 60)).png()) }
        let all = try Samples.badges.map(picture)
        XCTAssertEqual(Set(all).count, all.count)
        let bare = IdentityBadgeSpec(name: "Work", style: .usageTile, tint: .hex(0x6366f1)), v = Variant(width: 60)
        var letters = bare; letters.style = .monogram
        XCTAssertEqual(Stage(IdentityBadgeView(bare).padding(10), v).png(), Stage(IdentityBadgeView(letters).padding(10), v).png())
        XCTAssertNotEqual(Stage(Samples.badge(bare).padding(10), v).png(), Stage(IdentityBadgeView(letters).padding(10), v).png())
        // a badge in a disabled view is drawn as one that is off
        var off = letters; off.enabled = false
        XCTAssertEqual(Stage(IdentityBadgeView(letters).disabled(true).padding(10), v).png(), Stage(IdentityBadgeView(off).padding(10), v).png())

        off.providerPip = Samples.pip
        let said = Stage(IdentityBadgeView(off), v).elements.filter { !$0.label.isEmpty }
        XCTAssertEqual(said.map(\.label), ["Work, First"]); XCTAssertEqual(said.map(\.value), ["unavailable"])
    }

    // MARK: Reduce motion

    @MainActor private final class Turn: ObservableObject { @Published var on = false }
    private struct Turning<V: View>: View {
        @ObservedObject var turn: Turn
        let still: Bool
        @ViewBuilder let view: (Bool) -> V
        var body: some View { view(turn.on).padding(12).environment(\._accessibilityReduceMotion, still) }
    }

    /// Whether a view is as it will be right after the app changes it in a long animation of its own.
    private func isAtOnce<V: View>(still: Bool, @ViewBuilder _ view: @escaping (Bool) -> V) throws -> Bool {
        let turn = Turn(), stage = Stage(Turning(turn: turn, still: still, view: view), Variant(width: 120))
        let before = try XCTUnwrap(stage.png())
        withAnimation(.linear(duration: 1.5)) { turn.on = true }
        stage.settle(0.05)
        let soon = try XCTUnwrap(stage.png())
        stage.settle(2)
        let after = try XCTUnwrap(stage.png())
        XCTAssertNotEqual(before, after, "the change shows nothing")
        return soon == after
    }

    func testWithReduceMotionASwitchAndABadgeChangeAtOnce() throws {
        // (each part of the key: its face and lamp, and its fading when unavailable)
        func key(_ on: Bool) -> some View { LEDSwitchKey(on: on) {} }
        func fading(_ on: Bool) -> some View { LEDSwitchKey(on: true) {}.disabled(on) }
        func badge(_ on: Bool) -> some View { IdentityBadgeView(IdentityBadgeSpec(name: on ? "Work" : "Home", style: on ? .ring : .monogram, tint: .hex(on ? 0xeab308 : 0x6366f1))) }
        XCTAssertTrue(try isAtOnce(still: true, key)); XCTAssertTrue(try isAtOnce(still: true, fading)); XCTAssertTrue(try isAtOnce(still: true, badge))
        // without it they move: the check can see a movement
        XCTAssertFalse(try isAtOnce(still: false, fading)); XCTAssertFalse(try isAtOnce(still: false, badge))
    }

    // MARK: Behind a window and a panel

    /// Both run on this macOS, in every face and contrast, and leave what they are behind where it was. The system draws a window's
    /// background and a panel's glass itself, never into a picture taken offscreen; what cl_ui draws, Increased Contrast's plate, is looked at.
    func testAWindowsAndAPanelsChromeAreDrawn() throws {
        let words = Text("Words").labelEdgeWatch("[words]").padding(20)
        for f in Face.allCases { for hc in [false, true] {
            let v = Variant(face: f, highContrast: hc, width: 200), plain = Stage(words, v)
            let window = Stage(words.clWindowChrome(.window), v), panel = Stage(words.clWindowChrome(.panel(radius: 8)), v)
            for s in [window, panel] {
                XCTAssertEqual(s.frames.count, 1); XCTAssertEqual(s.frames, plain.frames, "\(v)"); XCTAssertEqual(s.cut, [])
                _ = try Picture(s)
            }
            guard hc else { continue }
            // the plate's outline down its left side, against the plate inside it
            let p = try Picture(panel), middle = panel.host.bounds.midY
            XCTAssertGreaterThan(apart(try p.at(0.5, middle), try p.at(8, middle)), 0.3, "\(v)")
        } }
    }
}
