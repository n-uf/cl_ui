// How much of a limit is used, as a bar: plain numbers in, no rule of its own. The app says the level; the bar never works it out.

import SwiftUI

/// What a meter shows, in plain values.
public struct UsageMeterValue: Hashable, Sendable {
    /// What is measured ("Week"): read out, not drawn.
    public var name: String
    /// 0…100, or nil when there is no number.
    public var percent: Double?
    public var tone: LevelTone
    /// Old numbers: the lit part is hatched and grey.
    public var stale: Bool
    /// How much of the window has passed, 0…100, for the tick across the bar; nil: no tick.
    public var elapsed: Double?

    public init(name: String, percent: Double?, tone: LevelTone, stale: Bool = false, elapsed: Double? = nil) {
        self.name = name; self.percent = percent; self.tone = tone; self.stale = stale; self.elapsed = elapsed
    }

    /// The lit share, 0…1.
    var share: CGFloat { CGFloat(min(max(percent ?? 0, 0), 100)) / 100 }

    /// How many of `count` segments are lit: the nearest number, but anything above 0 lights the first (3 % never reads as nothing).
    func lit(of count: Int) -> Int { share > 0 ? max(1, Int((share * CGFloat(count)).rounded())) : 0 }

    /// "38%", with "old numbers" and the window's share when they apply.
    public var spoken: String {
        [percent.map { "\(Int($0.rounded()))%" } ?? "no number", stale ? "old numbers" : nil,
         elapsed.map { "\(Int($0.rounded()))% of the window gone" }].compactMap { $0 }.joined(separator: ", ")
    }
}

public struct UsageMeterBar: View {
    public enum Style: Hashable, Sendable {
        /// One bar, its fill rounded.
        case solid
        /// Separate lamps, in the bar's tone.
        case segments(Int)
    }
    public let value: UsageMeterValue
    public var style: Style
    public var height: CGFloat
    public var glow: Bool
    /// The colour of a segment by its place, 0…100 at its right end (a bar whose lamps go from green to red); nil: all in the tone.
    public var segmentTone: ((Double) -> LevelTone)?
    @Environment(\.face) private var face
    @Environment(\.colorScheme) private var scheme

    public init(_ value: UsageMeterValue, style: Style = .solid, height: CGFloat = 6, glow: Bool = true, segmentTone: ((Double) -> LevelTone)? = nil) {
        self.value = value; self.style = style; self.height = height; self.glow = glow; self.segmentTone = segmentTone
    }

    private func paint(_ tone: LevelTone) -> Color { face.highContrast ? face.levelColor(tone) : LevelPalette.color(tone).color }

    public var body: some View {
        Group {
            switch style {
            case .solid: solid
            case .segments(let n): segments(max(1, n))
            }
        }
        .frame(height: height)
        .overlay { if let e = value.elapsed { ElapsedTick(elapsed: e, barHeight: height) } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(value.name)
        .accessibilityValue(value.spoken)
    }

    private var solid: some View {
        GeometryReader { g in
            let w = max(height, g.size.width * value.share), c = paint(value.tone)
            ZStack(alignment: .leading) {
                Capsule().fill(face.meterOff)
                if value.share > 0 && value.stale {
                    Capsule().fill(StaleHatch.paint(face, scheme)).frame(width: w)
                } else if value.share > 0 {
                    // the fill fades in at its left end; crimson, and Increased Contrast, are drawn whole
                    Capsule()
                        .fill(LinearGradient(colors: [c.opacity(value.tone == .crimson || face.highContrast ? 1 : 0.7), c], startPoint: .leading, endPoint: .trailing))
                        .frame(width: w)
                        .shadow(color: glow && !face.highContrast ? c.opacity(0.5) : .clear, radius: 4)
                }
                if face.highContrast { Capsule().strokeBorder(face.hairline, lineWidth: 1) }
            }
        }
    }

    private func segments(_ count: Int) -> some View {
        let lit = value.lit(of: count)
        return HStack(spacing: 3) {
            ForEach(0..<count, id: \.self) { i in
                let c = paint(segmentTone?(Double(i + 1) / Double(count) * 100) ?? value.tone)
                let on = i < lit, plain = value.stale || face.highContrast, onLight = face.active && face.light
                let shape = RoundedRectangle(cornerRadius: face.active ? 1.5 : 2)
                shape.fill(on ? (value.stale ? AnyShapeStyle(StaleHatch.paint(face, scheme)) : AnyShapeStyle(c)) : face.meterOff)
                    .brightness(on && !plain && onLight ? -0.08 : 0)
                    .shadow(color: on && glow && !plain && !onLight ? c.opacity(0.5) : .clear, radius: 2.5)
                    .overlay { if face.highContrast { shape.strokeBorder(face.hairline, lineWidth: 1) } }
            }
        }
    }
}

/// The white tick of time gone across a bar: 1.5 pt wide, a little proud of it above and below, with a soft dark edge so it shows on any
/// plate.
struct ElapsedTick: View {
    let elapsed: Double
    let barHeight: CGFloat
    static let width: CGFloat = 1.5
    static func height(forBar h: CGFloat) -> CGFloat { h + (h < 4 ? 3 : 4) }
    /// Its place along a bar `width` wide, kept inside the bar's ends.
    static func x(_ elapsed: Double, in width: CGFloat) -> CGFloat {
        min(max(width * CGFloat(min(max(elapsed, 0), 100)) / 100, Self.width / 2), max(width - Self.width / 2, Self.width / 2))
    }
    @Environment(\.face) private var face

    var body: some View {
        GeometryReader { g in
            Capsule().fill(Color.white.opacity(face.highContrast ? 1 : 0.9))
                .frame(width: Self.width, height: Self.height(forBar: barHeight))
                .background { if face.highContrast { Capsule().stroke(Color.black, lineWidth: 1.5) } }
                .shadow(color: .black.opacity(0.35), radius: 0.75)
                .position(x: Self.x(elapsed, in: g.size.width), y: g.size.height / 2)
        }
        .frame(height: barHeight)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
