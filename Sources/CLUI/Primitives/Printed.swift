// A printed label on the plate.

import AppKit
import SwiftUI

/// A printed label on the plate: small, spaced capitals.
public struct Printed: View {
    public let text: String
    public var size: CGFloat = 9.5
    @Environment(\.face) private var face
    public init(text: String, size: CGFloat = 9.5) {
        self.text = text; self.size = size
    }
    public var body: some View {
        Text(text).font(.system(size: size, weight: .semibold)).tracking(size * 0.16).textCase(.uppercase)
            .foregroundStyle(face.print).lineLimit(1).fixedSize()
    }
}
