// Pickers made of separate keys: a window's pages, and a strip of choices.

import AppKit
import SwiftUI

/// Dashboard / Settings: black anodised keys (silver on Silver), the current page latched with the orange strip.
public struct PageKeys<Value: Hashable>: View {
    public let options: [Value]
    @Binding public var selection: Value
    public var height: CGFloat = 28
    public let title: (Value) -> String

    public init(options: [Value], selection: Binding<Value>, height: CGFloat = 28, title: @escaping (Value) -> String) {
        self.options = options; self._selection = selection; self.height = height; self.title = title
    }

    public var body: some View {
        HStack(spacing: 6) {
            ForEach(options, id: \.self) { o in
                Button { selection = o } label: {
                    KeyLook(kind: .page, latched: o == selection, height: height, hPad: 13) { Text(title(o)) }
                }
                .buttonStyle(PressableKey())
            }
        }
    }
}

/// A picker drawn as separate keys in a strip, the chosen one latched with its strip lit (the history period).
public struct KeyPicker<Value: Hashable>: View {
    public let options: [Value]
    @Binding public var selection: Value
    public let title: (Value) -> String
    @Environment(\.face) private var face

    public init(options: [Value], selection: Binding<Value>, title: @escaping (Value) -> String) {
        self.options = options; self._selection = selection; self.title = title
    }

    public var body: some View {
        HStack(spacing: 5) {
            ForEach(options, id: \.self) { o in
                Button { selection = o } label: {
                    KeyLook(latched: o == selection, height: 22, hPad: 10) { Text(title(o)) }
                }
                .buttonStyle(PressableKey())
            }
        }
        .padding(4)
        .background(SurfaceShape(surface: face.strip, radius: 6))
    }
}
