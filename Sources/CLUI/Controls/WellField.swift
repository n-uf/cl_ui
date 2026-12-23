// A text field in a recessed well.

import AppKit
import SwiftUI

/// A text field drawn as a well, like the pop-ups: the address when signing in to another account. As wide as it's
/// given; Return submits, Esc cancels. Whenever the field isn't being typed in, `standIn` may give a view in its text's
/// place (the app's: an address drawn as its one stand-in with Show emails off, AddressWellField): the field's own text is
/// not drawn then (never real text under a blur), and a click goes through to the field.
public struct WellField: View {
    public let placeholder: String
    @Binding public var text: String
    public var onSubmit: () -> Void = {}
    public var onCancel: () -> Void = {}
    /// The view in the text's place while the field isn't being typed in, or nil for the text itself.
    public var standIn: (String) -> AnyView? = { _ in nil }
    @FocusState private var focused: Bool
    @Environment(\.face) private var face

    public init(placeholder: String, text: Binding<String>, onSubmit: @escaping () -> Void = {}, onCancel: @escaping () -> Void = {},
                standIn: @escaping (String) -> AnyView? = { _ in nil }) {
        self.placeholder = placeholder; self._text = text; self.onSubmit = onSubmit; self.onCancel = onCancel; self.standIn = standIn
    }

    /// What shows in place of the text: the stand-in, when there is one and the field isn't focused.
    private var shown: AnyView? { focused ? nil : standIn(text) }

    public var body: some View {
        let shown = shown
        TextField("", text: $text, prompt: Text(placeholder).foregroundColor(Color.white.opacity(0.32)))
            .textFieldStyle(.plain).font(.system(size: 12)).foregroundStyle(Color.hex(0xececee))
            .environment(\.colorScheme, .dark)             // the well is dark on every face: a light caret
            .opacity(shown != nil ? 0 : 1)
            .accessibilityHidden(shown != nil)     // (the stand-in speaks for it, never the text)
            .overlay(alignment: .leading) {
                if let shown {
                    shown.font(.system(size: 12)).foregroundStyle(Color.hex(0xececee))
                        .allowsHitTesting(false)
                }
            }
            .focused($focused)
            .onSubmit(onSubmit)
            .onExitCommand(perform: onCancel)
            .padding(.horizontal, 9).frame(height: 22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(WellShape(well: Well(stops: Well.flat(face.menuFill), inner: .black(0.75), lip: face.light ? .white(0.6) : .white(0.05)), radius: 4))
            .onAppear { focused = true }
    }
}
