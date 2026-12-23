// A screen's live value.

import Combine

/// The app owns the feed and sets `value` on its own triggers (a timer, a file that changed); a screen observes it. Setting a value equal
/// to the current one publishes nothing, so a refresh that finds no change redraws nothing. The read that fills it happens in the app,
/// never in a view's `body`.
@MainActor public final class Feed<Value: Equatable>: ObservableObject {
    private var stored: Value

    public init(_ value: Value) { stored = value }

    public var value: Value {
        get { stored }
        set {
            guard newValue != stored else { return }
            objectWillChange.send()
            stored = newValue
        }
    }
}
