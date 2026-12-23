// Tokens: the faces and what each part of a panel is drawn with.

import AppKit
import SwiftUI

public enum Face: String, CaseIterable, Identifiable {
    case std, black, silver
    public var id: String { rawValue }
    public var title: String { self == .std ? "Std" : self == .black ? "Black" : "Silver" }
    public var isLight: Bool { self == .silver }
    public var appearance: NSAppearance? { NSAppearance(named: isLight ? .aqua : .darkAqua) }
    public var theme: FaceTheme { FaceTheme.of(self) }
}

// MARK: - Tokens

/// The five level colours, as tokens: what a usage level is drawn in (green, amber, red, crimson in Display P3, and grey for
/// none). Painter keeps its own copy, since the Dock tile plug-in compiles it and links none of this; a check keeps the two
/// equal.
public enum LevelInk {
    public static let green = NSColor(srgbRed: 0x22/255, green: 0xc5/255, blue: 0x5e/255, alpha: 1)
    public static let amber = NSColor(srgbRed: 0xf5/255, green: 0x9e/255, blue: 0x0b/255, alpha: 1)
    public static let red = NSColor(srgbRed: 0xef/255, green: 0x44/255, blue: 0x44/255, alpha: 1)
    public static let crimson = NSColor(displayP3Red: 0xeb/255, green: 0x44/255, blue: 0x5b/255, alpha: 1)
    public static let grey = NSColor(srgbRed: 0x6b/255, green: 0x72/255, blue: 0x80/255, alpha: 1)

    /// A tone's colour.
    public static func color(_ t: LevelTone) -> NSColor {
        switch t {
        case .grey: return grey
        case .green: return green
        case .amber: return amber
        case .red: return red
        case .crimson: return crimson
        }
    }
}

/// A level as the look draws it: grey (no level), green, amber, red or crimson (the app maps its own levels to these). Not
/// `none`: a `.none` would be ambiguous with Optional's beside an app's `levelColor(_ p: Double?)`.
public enum LevelTone { case grey, green, amber, red, crimson }

extension Color {
    /// 0xRRGGBB in sRGB.
    public static func hex(_ v: UInt32, _ a: Double = 1) -> Color {
        Color(.sRGB, red: Double((v >> 16) & 0xff) / 255, green: Double((v >> 8) & 0xff) / 255, blue: Double(v & 0xff) / 255, opacity: a)
    }
    public static func white(_ a: Double) -> Color { Color.white.opacity(a) }
    public static func black(_ a: Double) -> Color { Color.black.opacity(a) }
}

/// Fine brushing: alternating 1 pt light and dark lines.
public struct GrainSpec: Hashable {
    public var vertical: Bool
    public var hi: Double
    public var lo: Double

    public init(vertical: Bool, hi: Double, lo: Double) {
        self.vertical = vertical; self.hi = hi; self.lo = lo
    }
}

/// A raised surface: a top-to-bottom gradient, brushing, a bevel (light top edge, dark bottom edge), an outline,
/// a hard bottom edge (keys) and a drop shadow.
public struct Finish {
    public var stops: [Gradient.Stop]
    public var grain: GrainSpec? = nil
    public var hi: Color = .clear
    public var lo: Color = .clear
    public var ring: Color? = nil
    public var edge: Color? = nil
    public var shadow: Color = .clear
    public var shadowRadius: CGFloat = 0
    public var shadowY: CGFloat = 0

    public init(stops: [Gradient.Stop], grain: GrainSpec? = nil, hi: Color = .clear, lo: Color = .clear, ring: Color? = nil,
                edge: Color? = nil, shadow: Color = .clear, shadowRadius: CGFloat = 0, shadowY: CGFloat = 0) {
        self.stops = stops; self.grain = grain; self.hi = hi; self.lo = lo; self.ring = ring; self.edge = edge
        self.shadow = shadow; self.shadowRadius = shadowRadius; self.shadowY = shadowY
    }

    public static func stops(_ c: (UInt32, Double)...) -> [Gradient.Stop] { c.map { .init(color: .hex($0.0), location: $0.1) } }
}

/// A recess in the plate: its fill, an inner shadow, an inner outline and a light lip under it.
public struct Well {
    public var stops: [Gradient.Stop]
    public var grain: GrainSpec? = nil
    public var inner: Color = .black(0.75)
    public var innerRadius: CGFloat = 1.5
    public var innerY: CGFloat = 1
    public var ring: Color? = nil        // inside the edge
    public var outerRing: Color? = nil   // around it
    public var lip: Color = .white(0.05)

    public init(stops: [Gradient.Stop], grain: GrainSpec? = nil, inner: Color = .black(0.75), innerRadius: CGFloat = 1.5,
                innerY: CGFloat = 1, ring: Color? = nil, outerRing: Color? = nil, lip: Color = .white(0.05)) {
        self.stops = stops; self.grain = grain; self.inner = inner; self.innerRadius = innerRadius; self.innerY = innerY
        self.ring = ring; self.outerRing = outerRing; self.lip = lip
    }

    public static func flat(_ c: Color) -> [Gradient.Stop] { [.init(color: c, location: 0), .init(color: c, location: 1)] }
}

public enum Surface {
    case raised(Finish)
    case recessed(Well)
}

public struct FaceTheme {
    public let face: Face
    /// False for the default value outside the cl_audit window (the Dock icons' panels keep their own look).
    public var active = true
    public var light: Bool { face.isLight }

    // printing
    public var text: Color
    public var soft: Color
    public var muted: Color
    public var faint: Color
    public var print: Color           // printed uppercase labels
    public var rule: Color            // engraved line, dark part
    public var ruleHi: Color          // and its light lip
    public var link: Color
    public var caution: Color
    public var danger: Color
    public var ok: Color
    public var levelGreen: Color
    public var levelAmber: Color
    public var levelRed: Color
    public var levelCrimson: Color

    // surfaces
    public var chassis: Finish
    public var module: Finish
    public var moduleRadius: CGFloat
    public var strip: Surface         // key strips and the profile strip
    public var win: Well              // content windows inside a module
    public var chart: Well
    public var track: Well
    public var trackLegend: Color
    public var segOff: Color

    // keys
    public var key: Finish
    public var keyDown: Finish
    public var legend: Color
    public var legendShadow: Color
    public var legendShadowY: CGFloat
    public var pageKey: Finish
    public var pageKeyDown: Finish
    public var pageLegend: Color
    public var primary: Finish
    public var ledOff: Color

    // display windows
    public var display: Well
    public var displayText: Color
    public var displayGlow: Bool
    public var displaySheen: Bool

    // menus stay dark recesses in every face
    public var menuFill: Color

    public static let led = Color(.sRGB, red: 1, green: 122 / 255, blue: 61 / 255, opacity: 1)          // the orange LED / strip
    public static let ledOn = Color(.sRGB, red: 74 / 255, green: 222 / 255, blue: 128 / 255, opacity: 1) // a switch that is on
    /// The display's own print, lit full: switching, and the account switched to.
    public static let mint = Color(.sRGB, red: 127 / 255, green: 249 / 255, blue: 234 / 255, opacity: 1)
    public static let glow = Color(.sRGB, red: 127 / 255, green: 249 / 255, blue: 234 / 255, opacity: 1)

    public static let std = FaceTheme.of(.std)

    public static func of(_ face: Face) -> FaceTheme {
        let gunmetal = Finish(stops: Finish.stops((0x74746f, 0), (0x52524e, 1)), grain: GrainSpec(vertical: true, hi: 0.06, lo: 0.06),
                              hi: .white(0.28), lo: .black(0.35), ring: .hex(0x2e2e2c), edge: .hex(0x121211),
                              shadow: .black(0.45), shadowRadius: 3.5, shadowY: 3)
        var gunmetalDown = gunmetal
        gunmetalDown.stops = Finish.stops((0x6a6a65, 0), (0x4a4a46, 1)); gunmetalDown.grain = GrainSpec(vertical: true, hi: 0.05, lo: 0.06)
        gunmetalDown.hi = .white(0.2); gunmetalDown.lo = .black(0.3); gunmetalDown.shadowRadius = 2; gunmetalDown.shadowY = 2
        let anodised = Finish(stops: Finish.stops((0x3b3b3e, 0), (0x1d1d1f, 1)), grain: GrainSpec(vertical: true, hi: 0.035, lo: 0.05),
                              hi: .white(0.14), lo: .black(0.6), ring: .black, edge: .black,
                              shadow: .black(0.5), shadowRadius: 3.5, shadowY: 3)
        var anodisedDown = anodised
        anodisedDown.hi = .white(0.08); anodisedDown.shadowRadius = 2; anodisedDown.shadowY = 2
        let aluLight = Finish(stops: Finish.stops((0xe4e4e0, 0), (0xbdbdb8, 1)), grain: GrainSpec(vertical: true, hi: 0.12, lo: 0.035),
                              hi: .white(0.8), lo: .black(0.25), ring: .hex(0x1a1a1a), edge: .hex(0x111111),
                              shadow: .black(0.35), shadowRadius: 3, shadowY: 2)
        let darkWin = Well(stops: Well.flat(.black(0.27)))
        let darkDisplay = Well(stops: Finish.stops((0x030607, 0), (0x0a1113, 0.7), (0x0c1517, 1)), inner: .black(0.9), innerRadius: 1.5, innerY: 1,
                               ring: .white(0.035), outerRing: .black(0.55), lip: .white(0.07))
        let raisedStrip = Finish(stops: Finish.stops((0x3a3a3d, 0), (0x2c2c2f, 1)), grain: GrainSpec(vertical: true, hi: 0.028, lo: 0.035),
                                 hi: .white(0.1), lo: .black(0.4), ring: .hex(0x0b0b0c), shadow: .black(0.3), shadowRadius: 6, shadowY: 4)

        var t = FaceTheme(
            face: face,
            text: .hex(0xececee), soft: .hex(0xececee, 0.82), muted: .hex(0x9a9aa0), faint: .hex(0x6e6e74),
            print: .white(0.5), rule: .black(0.45), ruleHi: .white(0.035),
            link: .hex(0xe8a07f), caution: .hex(0xf59e0b), danger: .hex(0xf87171), ok: .hex(0x22c55e),
            levelGreen: Color(nsColor: LevelInk.green), levelAmber: Color(nsColor: LevelInk.amber), levelRed: Color(nsColor: LevelInk.red),
            levelCrimson: Color(nsColor: LevelInk.crimson),
            chassis: Finish(stops: Finish.stops((0x232325, 0), (0x1b1b1d, 0.3), (0x19191b, 1)), grain: GrainSpec(vertical: true, hi: 0.028, lo: 0.035)),
            module: Finish(stops: Finish.stops((0x29292b, 0), (0x222224, 1)), grain: GrainSpec(vertical: true, hi: 0.028, lo: 0.035),
                           hi: .white(0.07), lo: .black(0.35), ring: .hex(0x0c0c0d), shadow: .black(0.25), shadowRadius: 6, shadowY: 4),
            moduleRadius: 10,
            strip: .raised(raisedStrip),
            win: darkWin,
            chart: Well(stops: Well.flat(.hex(0x0e1011))),
            track: Well(stops: Well.flat(.black(0.3)), inner: .black(0.7)),
            trackLegend: .hex(0x9a9aa0),
            segOff: .black(0.38),
            key: gunmetal, keyDown: gunmetalDown, legend: .hex(0xf1f1f0), legendShadow: .black(0.35), legendShadowY: -1,
            pageKey: anodised, pageKeyDown: anodisedDown, pageLegend: .hex(0xe9e9e9),
            primary: aluLight, ledOff: .hex(0x3a3532),
            display: darkDisplay, displayText: FaceTheme.glow, displayGlow: true, displaySheen: true,
            menuFill: .hex(0x121315))

        switch face {
        case .std:
            break
        case .black:
            t.print = .white(0.62)
            t.chassis = Finish(stops: Finish.stops((0x1d1d1f, 0), (0x141416, 0.4), (0x111113, 1)), grain: GrainSpec(vertical: false, hi: 0.025, lo: 0.05))
            t.module = Finish(stops: Finish.stops((0x2b2b2d, 0), (0x1e1e20, 0.6), (0x19191b, 1)), grain: GrainSpec(vertical: false, hi: 0.035, lo: 0.05),
                              hi: .white(0.14), lo: .black(0.6), ring: .hex(0x050505), shadow: .black(0.4), shadowRadius: 8, shadowY: 6)
            t.moduleRadius = 4
            t.strip = .recessed(Well(stops: Finish.stops((0x19191b, 0), (0x121214, 1)), grain: GrainSpec(vertical: false, hi: 0.03, lo: 0.05),
                                     inner: .black(0.75), innerRadius: 1.5, innerY: 1, ring: .black(0.5), lip: .white(0.07)))
            t.win = Well(stops: Well.flat(.black(0.2)), inner: .black(0.55), innerRadius: 1, innerY: 1, ring: .white(0.04), lip: .white(0.06))
            t.chart = t.win
        case .silver:
            t.text = .hex(0x1c1c1e); t.soft = .hex(0x2c2c2f); t.muted = .hex(0x46464b); t.faint = .hex(0x5e5e63)
            t.print = .hex(0x141414, 0.62); t.rule = .black(0.22); t.ruleHi = .white(0.45)
            t.link = .hex(0xa8461a); t.caution = .hex(0x8a4f00); t.danger = .hex(0xb42318); t.ok = .hex(0x11743a)
            t.levelGreen = .hex(0x13803a); t.levelAmber = .hex(0xb25f00); t.levelRed = .hex(0xc0271b)
            t.levelCrimson = .hex(0xa8133e)   // bluish beside levelRed, 6.9:1 on #f6f7f8, 6.4:1 on #eceef0
            t.chassis = Finish(stops: Finish.stops((0xd0d2d3, 0), (0xc2c4c5, 0.45), (0xb9bbbc, 1)), grain: GrainSpec(vertical: false, hi: 0.2, lo: 0.025))
            t.module = Finish(stops: Finish.stops((0xe0e2e3, 0), (0xd0d2d3, 0.55), (0xc6c8c9, 1)), grain: GrainSpec(vertical: false, hi: 0.24, lo: 0.025),
                              hi: .white(0.95), lo: .black(0.18), ring: .black(0.32), shadow: .black(0.16), shadowRadius: 5, shadowY: 3)
            t.moduleRadius = 4
            let silverRecess = Well(stops: Finish.stops((0xa9a9a4, 0), (0xb9b9b4, 1)), grain: GrainSpec(vertical: false, hi: 0.14, lo: 0.03),
                                    inner: .black(0.35), innerRadius: 1.5, innerY: 1, ring: .black(0.12), lip: .white(0.6))
            t.strip = .recessed(silverRecess)
            t.track = silverRecess
            t.trackLegend = .hex(0x3e3e42)
            t.win = Well(stops: Finish.stops((0xf6f7f8, 0), (0xeceef0, 1)), inner: .black(0.12), innerRadius: 2.5, innerY: 3,
                         ring: .black(0.16), lip: .white(0.7))
            t.chart = t.win
            t.segOff = .black(0.11)
            let silver = Finish(stops: Finish.stops((0xededeb, 0), (0xc8c8c3, 1)), grain: GrainSpec(vertical: true, hi: 0.14, lo: 0.03),
                                hi: .white(0.95), lo: .black(0.18), ring: .hex(0x6d6d69), edge: .hex(0x4c4c49),
                                shadow: .black(0.22), shadowRadius: 3, shadowY: 3)
            var silverDown = silver
            silverDown.stops = Finish.stops((0xdadad6, 0), (0xbababa, 1)); silverDown.grain = GrainSpec(vertical: true, hi: 0.12, lo: 0.03)
            silverDown.hi = .white(0.6); silverDown.lo = .black(0.15); silverDown.shadow = .clear
            t.key = silver; t.keyDown = silverDown
            t.legend = .hex(0x232323); t.legendShadow = .white(0.55); t.legendShadowY = 1
            t.pageKey = silver; t.pageKeyDown = silverDown; t.pageLegend = .hex(0x232323)
            t.ledOff = .hex(0x8c8c88)
            t.display = Well(stops: Finish.stops((0xfbfcfc, 0), (0xeef0f1, 1)), inner: .black(0.14), innerRadius: 2, innerY: 2,
                             ring: .black(0.2), lip: .white(0.7))
            t.displayText = .hex(0x1c1e20)
            t.displayGlow = false
            t.displaySheen = false
            t.menuFill = .hex(0x141517)
        }
        return t
    }
}

private struct FaceKey: EnvironmentKey {
    static let defaultValue: FaceTheme = { var t = FaceTheme.of(.std); t.active = false; return t }()
}

extension EnvironmentValues {
    public var face: FaceTheme {
        get { self[FaceKey.self] }
        set { self[FaceKey.self] = newValue }
    }
}

extension View {
    /// The chosen face for everything inside, and the matching light or dark scheme.
    public func face(_ f: Face) -> some View {
        environment(\.face, f.theme).environment(\.colorScheme, f.isLight ? .light : .dark)
    }
}

extension FaceTheme {
    /// A level's colour for text: LevelInk's, a little darker on the light Silver plate. (The app's levelColor(_ p:)
    /// maps its usage levels to a tone: FacesApp.swift.)
    public func levelColor(_ tone: LevelTone) -> Color {
        guard active && light else { return Color(nsColor: LevelInk.color(tone)) }
        // the tone in this face's own colours
        switch tone {
        case .crimson: return levelCrimson
        case .red: return levelRed
        case .amber: return levelAmber
        case .green: return levelGreen
        case .grey: return Color(nsColor: LevelInk.grey)
        }
    }

    /// An unlit meter segment or an empty bar: sunk into the plate (outside the window: the panels' own grey).
    public var meterOff: AnyShapeStyle {
        active ? AnyShapeStyle(segOff.shadow(.inner(color: .black(light ? 0.12 : 0.5), radius: 0.6, y: 0.6)))
               : AnyShapeStyle(Color.primary.opacity(0.1))
    }
}
