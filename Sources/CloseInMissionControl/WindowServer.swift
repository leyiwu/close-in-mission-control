import AppKit
import CloseInMissionControlCore

/// What the window server knows about one of this app's windows.
enum WindowServer {
    /// The window server's entry for an AppKit window number, or nil when it has none.
    static func info(windowNumber: Int) -> [String: Any]? {
        guard let id = WindowNumbers.windowID(windowNumber) else { return nil }
        return (CGWindowListCopyWindowInfo([.optionIncludingWindow], id) as? [[String: Any]])?.first
    }

    static func check(windowNumber: Int) -> PanelCheck {
        let info = info(windowNumber: windowNumber)
        return PanelCheck.classify(
            onscreen: info?[kCGWindowIsOnscreen as String] as? Bool,
            alpha: info?[kCGWindowAlpha as String] as? Double
        )
    }
}
