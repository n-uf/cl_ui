// The (i) beside a setting.

import AppKit
import SwiftUI

/// The (i) next to a setting: click it for a short explanation in a popover (hover shows it too).
public struct InfoDot: View {
    public let text: String
    public var picture: AnyView? = nil
    @State private var open = false
    @State private var hover = false

    public init(text: String, picture: AnyView? = nil) {
        self.text = text; self.picture = picture
    }

    public var body: some View {
        Button { open.toggle() } label: {
            Image(systemName: open ? "info.circle.fill" : "info.circle")
                .font(.system(size: 10.5))
                .foregroundStyle(hover || open ? Color.secondary : Color.secondary.opacity(0.6))
                .frame(width: 16, height: 16)          // a bigger target than the glyph
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .help(text)
        .accessibilityLabel("About this setting")
        .popover(isPresented: $open, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 9) {
                Text(text).font(.system(size: 12)).fixedSize(horizontal: false, vertical: true)
                if let picture { picture }
            }
            .frame(width: 260, alignment: .leading).padding(12)
        }
    }
}
