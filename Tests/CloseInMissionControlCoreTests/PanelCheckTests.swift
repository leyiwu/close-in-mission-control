import Testing
@testable import CloseInMissionControlCore

@Suite struct PanelCheckTests {
    @Test func onScreenAndOpaqueIsShown() {
        #expect(PanelCheck.classify(onscreen: true, alpha: 1.0) == .shown)
    }

    @Test func onScreenAtNearZeroAlphaIsOnlyFading() {
        #expect(PanelCheck.classify(onscreen: true, alpha: 0.0009) == .fading)
    }

    // Seen 11-23 and 11-26: the window exists but will not come on screen.
    @Test func offScreenIsMissing() {
        #expect(PanelCheck.classify(onscreen: false, alpha: 1.0) == .missing)
        #expect(PanelCheck.classify(onscreen: false, alpha: 0.0) == .missing)
    }

    // Seen 12-09: the window server returned no entry for the window at all.
    @Test func unknownToTheWindowServerIsMissing() {
        #expect(PanelCheck.classify(onscreen: nil, alpha: nil) == .missing)
    }

    @Test func onScreenWithoutAnAlphaCountsAsShown() {
        #expect(PanelCheck.classify(onscreen: true, alpha: nil) == .shown)
    }

    // A menu-bar item's window number on macOS 26 does not fit in 32 bits; converting it with
    // CGWindowID(_:) crashed the app on launch (caught before release, 12-09).
    @Test func windowNumbersOutside32BitsHaveNoWindowID() {
        #expect(WindowNumbers.windowID(Int(UInt32.max) + 1) == nil)
        #expect(WindowNumbers.windowID(Int.max) == nil)
    }

    @Test func ordinaryWindowNumbersConvert() {
        #expect(WindowNumbers.windowID(5) == 5)
        #expect(WindowNumbers.windowID(Int(UInt32.max)) == UInt32.max)
    }

    @Test func zeroAndNegativeWindowNumbersHaveNoWindowID() {
        #expect(WindowNumbers.windowID(0) == nil)
        #expect(WindowNumbers.windowID(-1) == nil)
    }
}
