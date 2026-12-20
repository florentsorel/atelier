import AtelierCore
import CoreGraphics
import Testing

struct FullScreenSpaceDetectorTests {
    private let laptop = CGRect(x: 0, y: 0, width: 1512, height: 982)
    private let external = CGRect(x: 1512, y: -400, width: 2560, height: 1440)
    private let ownProcess: Int32 = 100
    private let otherProcess: Int32 = 200

    private func isFullScreen(_ windows: [OnScreenWindow]) -> Bool {
        FullScreenSpaceDetector.isFullScreenSpace(windows: windows, displays: [laptop, external], excludingProcessID: ownProcess)
    }

    @Test func aWindowCoveringADisplayIsFullScreen() {
        let window = OnScreenWindow(layer: 0, bounds: laptop, ownerProcessID: otherProcess)

        #expect(isFullScreen([window]))
    }

    @Test func aWindowCoveringTheSecondDisplayIsFullScreen() {
        let window = OnScreenWindow(layer: 0, bounds: external, ownerProcessID: otherProcess)

        #expect(isFullScreen([window]))
    }

    @Test func aWindowBelowTheMenuBarIsNotFullScreen() {
        let filled = CGRect(x: 0, y: 33, width: 1512, height: 949)
        let window = OnScreenWindow(layer: 0, bounds: filled, ownerProcessID: otherProcess)

        #expect(isFullScreen([window]) == false)
    }

    @Test func roundingOfAPointIsTolerated() {
        let window = OnScreenWindow(layer: 0, bounds: laptop.insetBy(dx: 0.5, dy: 0.5), ownerProcessID: otherProcess)

        #expect(isFullScreen([window]))
    }

    @Test func overlaysAboveRegularWindowsDoNotCount() {
        let menuBar = OnScreenWindow(layer: 24, bounds: laptop, ownerProcessID: otherProcess)

        #expect(isFullScreen([menuBar]) == false)
    }

    @Test func theAppsOwnWindowsDoNotCount() {
        let own = OnScreenWindow(layer: 0, bounds: laptop, ownerProcessID: ownProcess)

        #expect(isFullScreen([own]) == false)
    }

    @Test func anEmptySpaceIsNotFullScreen() {
        #expect(isFullScreen([]) == false)
    }
}
