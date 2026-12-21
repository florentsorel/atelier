import AtelierCore
import CoreGraphics
import Testing

struct DisplayGeometryTests {
    private let laptop = CGRect(x: 0, y: 0, width: 1512, height: 982)
    private let external = CGRect(x: 1512, y: -400, width: 2560, height: 1440)

    @Test func anAppKitFrameIsFlippedAgainstThePrimaryDisplay() {
        let topRight = CGRect(x: 1156, y: 546, width: 340, height: 420)

        let rect = DisplayGeometry.windowServerRect(fromAppKit: topRight, primaryDisplayHeight: 982)

        #expect(rect == CGRect(x: 1156, y: 16, width: 340, height: 420))
    }

    @Test func aFrameOnTheExternalDisplayAboveThePrimaryOneGetsANegativeY() {
        let high = CGRect(x: 2000, y: 1200, width: 340, height: 100)

        let rect = DisplayGeometry.windowServerRect(fromAppKit: high, primaryDisplayHeight: 982)

        #expect(rect.minY == -318)
        #expect(DisplayGeometry.display(containing: rect, among: [laptop, external]) == external)
    }

    @Test func theDisplayHoldingMostOfTheFrameWins() {
        let straddling = CGRect(x: 1400, y: 100, width: 340, height: 300)

        #expect(DisplayGeometry.display(containing: straddling, among: [laptop, external]) == external)
        #expect(DisplayGeometry.display(containing: straddling.offsetBy(dx: -200, dy: 0), among: [laptop, external]) == laptop)
    }

    @Test func aFrameOnNoDisplayHasNone() {
        let lost = CGRect(x: -2000, y: 0, width: 340, height: 420)

        #expect(DisplayGeometry.display(containing: lost, among: [laptop, external]) == nil)
        #expect(DisplayGeometry.display(containing: laptop, among: []) == nil)
    }

    @Test func aFrameTouchingADisplayEdgeIsNotOnIt() {
        let besideLaptop = CGRect(x: -340, y: 0, width: 340, height: 420)

        #expect(DisplayGeometry.display(containing: besideLaptop, among: [laptop]) == nil)
    }
}
