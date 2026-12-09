import CoreGraphics

/// What the window server says about a window the app has just put on screen.
public enum PanelCheck: Equatable, Sendable {
    /// On screen and visible.
    case shown
    /// On screen at near-zero alpha: macOS fading the window in or out. Not a fault.
    case fading
    /// Not on screen, or not known to the window server at all. This is the fault seen after
    /// the Mac wakes: the window has gone stale and does not come back by itself.
    case missing

    /// `onscreen` and `alpha` come from `CGWindowListCopyWindowInfo`. Pass nil for both when it
    /// returned no entry for the window, which means the window server does not know it.
    public static func classify(onscreen: Bool?, alpha: Double?) -> PanelCheck {
        guard let onscreen, onscreen else { return .missing }
        return (alpha ?? 1) > 0.5 ? .shown : .fading
    }
}

/// AppKit window numbers are `Int`, while the window server's window IDs are 32-bit. On macOS 26
/// a menu-bar item's window has a number outside that range, and converting it with
/// `CGWindowID(_:)` stops the app. Every conversion goes through here instead.
public enum WindowNumbers {
    /// The window server's ID for an AppKit window number, or nil when it has none.
    public static func windowID(_ number: Int) -> CGWindowID? {
        guard number > 0 else { return nil }
        return CGWindowID(exactly: number)
    }
}
