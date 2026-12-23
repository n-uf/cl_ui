// Finding a cut label: labels measure themselves, for checks only.

import AppKit
import SwiftUI

/// A settings label drawn so that part of it can't be read: a line lost (a one-line limit, too little height) or a word broken
/// across lines. Nothing here is ever drawn; it is reported through `CutLabelsKey` for a check to read.
public struct CutLabel: Hashable, CustomStringConvertible {
    public let label: String
    /// The width the label was given.
    public let width: CGFloat
    public let reason: String
    public var description: String { "\"\(label)\" at \(Int(width.rounded())) pt: \(reason)" }
}

/// Every cut label below a view (see `View.cutLabelWatch`, `View.collectingCutLabels`).
public struct CutLabelsKey: PreferenceKey {
    public static let defaultValue: [CutLabel] = []
    public static func reduce(value: inout [CutLabel], nextValue: () -> [CutLabel]) { value += nextValue() }
}

private struct ReportsCutLabelsKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// A check sets it (`View.collectingCutLabels`) so labels measure themselves; off in the apps, where nothing is measured.
    public var reportsCutLabels: Bool {
        get { self[ReportsCutLabelsKey.self] }
        set { self[ReportsCutLabelsKey.self] = newValue }
    }
}

private struct CutLabelWatch: ViewModifier {
    let text: String
    let font: Font
    let reserve: CGFloat
    @Environment(\.reportsCutLabels) private var on
    /// Only floating-point noise: the hidden copies are laid out in exactly the width the label was offered.
    private static var noise: CGFloat { 0.01 }

    func body(content: Content) -> some View {
        if on { content.background(probe) } else { content }
    }

    /// Hidden copies of the label, measured against the view they sit behind, which is as wide as the label was offered (less
    /// `reserve`, what shares the width: an (i)): the label in that width with no line limit (taller than the view: a line is lost)
    /// and each word on one line (wider than that width: a word is broken).
    private var probe: some View {
        GeometryReader { g in
            let offered = max(1, g.size.width - reserve)
            ZStack(alignment: .topLeading) {
                Text(text).font(font).frame(width: offered, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                    .background(GeometryReader { h in
                        Color.clear.preference(key: CutLabelsKey.self, value: h.size.height > g.size.height + 0.5
                            ? [CutLabel(label: text, width: offered, reason: "a line is lost")] : [])
                    })
                ForEach(Array(Set(text.split(separator: " ").map(String.init))), id: \.self) { word in
                    Text(word).font(font).fixedSize()
                        .background(GeometryReader { w in
                            Color.clear.preference(key: CutLabelsKey.self, value: w.size.width > offered + Self.noise
                                ? [CutLabel(label: text, width: offered, reason: "the word \"\(word)\" is broken")] : [])
                        })
                }
            }
            .hidden()
        }
    }
}

extension View {
    /// Reports (through `CutLabelsKey`, only while `reportsCutLabels` is on) when this view, a label of `text` in `font`, is
    /// drawn so that part of the text can't be read. Put it on a view as wide as the label was offered (the label's frame, or a
    /// `frame(maxWidth: .infinity, alignment: .leading)` round it), not on the text alone, whose own width is already tight;
    /// `reserve` is the width of what shares that view with the text (an (i) and its gap).
    public func cutLabelWatch(_ text: String, font: Font, reserve: CGFloat = 0) -> some View {
        modifier(CutLabelWatch(text: text, font: font, reserve: reserve))
    }

    /// For a check: turns `reportsCutLabels` on below this view and hands `report` every cut label drawn in it, each time they change.
    public func collectingCutLabels(_ report: @escaping ([CutLabel]) -> Void) -> some View {
        environment(\.reportsCutLabels, true).onPreferenceChange(CutLabelsKey.self, perform: report)
    }
}
