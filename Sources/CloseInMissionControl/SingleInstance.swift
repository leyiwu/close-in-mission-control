import AppKit

/// Keeps one copy of the app running. Two copies would each draw a × and each catch the same
/// click. A second copy can appear when the app exists in two places (Applications and a
/// download, or a build) or is started with `open -n`. The copy that started first keeps
/// running; a newer one asks it to show its window, then quits.
@MainActor
enum SingleInstance {
    /// Posted by a newer copy, addressed to the running copy by its process ID.
    private static let showWindow = Notification.Name("org.closeinmissioncontrol.app.showWindow")

    /// The copy this one should give way to: the one that started first, if it is not this one.
    static func olderCopy() -> NSRunningApplication? {
        guard let id = Bundle.main.bundleIdentifier else { return nil }
        let me = NSRunningApplication.current
        return NSRunningApplication.runningApplications(withBundleIdentifier: id)
            .filter { $0.processIdentifier != me.processIdentifier && !$0.isTerminated }
            .filter { startedBefore($0, me) }
            .min { startedBefore($0, $1) }
    }

    /// Earlier launch first. The same moment, or an unknown one, goes to the lower process ID,
    /// so two copies started together can never both decide to quit.
    private static func startedBefore(_ a: NSRunningApplication, _ b: NSRunningApplication) -> Bool {
        if let first = a.launchDate, let second = b.launchDate, first != second { return first < second }
        return a.processIdentifier < b.processIdentifier
    }

    /// Asks `copy` to show its window (unless `quietly`), lets it come to the front, and quits.
    static func handOver(to copy: NSRunningApplication, quietly: Bool) {
        if !quietly {
            // This copy was just opened, so it is the active app; let the running one take over.
            NSApp.yieldActivation(to: copy)
            DistributedNotificationCenter.default().postNotificationName(
                showWindow, object: String(copy.processIdentifier), userInfo: nil, deliverImmediately: true
            )
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { NSApp.terminate(nil) }
    }

    /// In the copy that keeps running: calls `handler` when a newer copy asks for the window.
    static func listen(_ handler: @escaping @MainActor @Sendable () -> Void) {
        let me = String(ProcessInfo.processInfo.processIdentifier)
        DistributedNotificationCenter.default().addObserver(forName: showWindow, object: me, queue: .main) { _ in
            MainActor.assumeIsolated { handler() }
        }
    }
}
