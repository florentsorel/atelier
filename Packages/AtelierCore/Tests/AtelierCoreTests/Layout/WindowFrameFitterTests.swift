import AtelierCore
import CoreGraphics
import Testing

struct WindowFrameFitterTests {
    private let laptop = CGRect(x: 0, y: 0, width: 1440, height: 875)
    private let external = CGRect(x: 1440, y: -200, width: 2560, height: 1415)

    @Test func aFrameInsideAScreenIsKept() {
        let frame = CGRect(x: 100, y: 100, width: 600, height: 400)

        #expect(WindowFrameFitter.fit(frame, into: [laptop, external]) == frame)
    }

    @Test func aFrameAcrossAnEdgeMovesBackInside() {
        let frame = CGRect(x: 1200, y: 700, width: 600, height: 400)

        let fitted = WindowFrameFitter.fit(frame, into: [laptop])

        #expect(fitted == CGRect(x: 840, y: 475, width: 600, height: 400))
    }

    @Test func aFrameGoesToTheScreenItOverlapsMost() {
        let frame = CGRect(x: 1340, y: 300, width: 600, height: 400)

        let fitted = WindowFrameFitter.fit(frame, into: [laptop, external])

        #expect(fitted == CGRect(x: 1440, y: 300, width: 600, height: 400))
    }

    @Test func aFrameOnAnUnpluggedScreenGoesToTheFirstScreen() {
        let frame = CGRect(x: 5000, y: 300, width: 600, height: 400)

        let fitted = WindowFrameFitter.fit(frame, into: [laptop])

        #expect(fitted == CGRect(x: 840, y: 300, width: 600, height: 400))
    }

    @Test func aFrameLargerThanTheScreenShrinksToIt() {
        let frame = CGRect(x: -50, y: -50, width: 2000, height: 1200)

        #expect(WindowFrameFitter.fit(frame, into: [laptop]) == laptop)
    }

    @Test func withNoScreenTheFrameIsKept() {
        let frame = CGRect(x: 5000, y: 300, width: 600, height: 400)

        #expect(WindowFrameFitter.fit(frame, into: []) == frame)
    }

    @Test func cascadeOpensBelowAndRightOfTheAnchor() {
        let anchor = CGRect(x: 100, y: 200, width: 800, height: 600)

        let first = WindowFrameFitter.cascade(size: CGSize(width: 400, height: 300), from: anchor, step: 1, in: [laptop])
        let second = WindowFrameFitter.cascade(size: CGSize(width: 400, height: 300), from: anchor, step: 2, in: [laptop])

        #expect(first == CGRect(x: 124, y: 476, width: 400, height: 300))
        #expect(second == CGRect(x: 148, y: 452, width: 400, height: 300))
    }

    @Test func cascadeStaysOnScreen() {
        let anchor = CGRect(x: 1200, y: 0, width: 240, height: 200)

        let frame = WindowFrameFitter.cascade(size: CGSize(width: 400, height: 300), from: anchor, step: 1, in: [laptop])

        #expect(frame == CGRect(x: 1040, y: 0, width: 400, height: 300))
    }
}
