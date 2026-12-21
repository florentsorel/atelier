import AtelierCore
import Foundation
import Testing

struct WidgetBoardTests {
    private let board = WidgetBoard(widgets: [.agent, .terminal, .preview])

    @Test func everyWidgetStartsDocked() {
        #expect(board.dockedWidgets == [.agent, .terminal, .preview])
        #expect(board.detachedWidgets.isEmpty)
    }

    @Test func duplicateWidgetsAreKeptOnce() {
        let board = WidgetBoard(widgets: [.terminal, .agent, .terminal])

        #expect(board.widgets == [.terminal, .agent])
    }

    @Test func detachingMovesTheWidgetOutAndKeepsTheOrder() {
        var board = board

        let moved = board.detach(.terminal)

        #expect(moved)
        #expect(board.placement(of: .terminal) == .detached)
        #expect(board.dockedWidgets == [.agent, .preview])
        #expect(board.detachedWidgets == [.terminal])
    }

    @Test func detachingTwiceMovesOnce() {
        var board = board
        board.detach(.terminal)

        let movedAgain = board.detach(.terminal)

        #expect(movedAgain == false)
    }

    @Test func aWidgetTheTaskDoesNotHaveCannotBeDetached() {
        var board = board

        let moved = board.detach(.diff)

        #expect(moved == false)
        #expect(board.placement(of: .diff) == nil)
        #expect(board.detachedWidgets.isEmpty)
    }

    @Test func attachingDocksTheWidgetAgain() {
        var board = board
        board.detach(.preview)

        let moved = board.attach(.preview)

        #expect(moved)
        #expect(board.placement(of: .preview) == .docked)
        #expect(board.dockedWidgets == [.agent, .terminal, .preview])
    }

    @Test func attachingADockedWidgetDoesNothing() {
        var board = board

        let moved = board.attach(.agent)

        #expect(moved == false)
        #expect(board == WidgetBoard(widgets: [.agent, .terminal, .preview]))
    }

    @Test func closingAWidgetWindowDocksTheWidget() {
        var board = board
        board.detach(.terminal)

        let moved = board.windowClosed(.terminal)

        #expect(moved)
        #expect(board.placement(of: .terminal) == .docked)
    }

    @Test func survivesASaveAndALoad() throws {
        var board = board
        board.detach(.terminal)
        board.detach(.agent)

        let data = try JSONEncoder().encode(board)
        let loaded = try JSONDecoder().decode(WidgetBoard.self, from: data)

        #expect(loaded == board)
        #expect(loaded.detachedWidgets == [.agent, .terminal])
    }

    @Test func addingAWidgetDocksItAtTheEnd() {
        var board = WidgetBoard(widgets: [.agent])

        let addedTerminal = board.add(.terminal)
        let addedAgentAgain = board.add(.agent)

        #expect(addedTerminal)
        #expect(addedAgentAgain == false)
        #expect(board.widgets == [.agent, .terminal])
        #expect(board.placement(of: .terminal) == .docked)
    }

    @Test func attachAllDocksEveryWidgetAndSaysWhichMoved() {
        var board = board
        board.detach(.preview)
        board.detach(.agent)

        let moved = board.attachAll()

        #expect(moved == [.agent, .preview])
        #expect(board.detachedWidgets.isEmpty)
        let movedAgain = board.attachAll()
        #expect(movedAgain.isEmpty)
    }

    @Test func aFrameIsKeptPerWidgetAndAcrossAttaching() {
        var board = board
        let frame = WidgetFrame(x: 100, y: 200, width: 640, height: 480)
        board.detach(.agent)

        let changed = board.setFrame(frame, of: .agent)
        board.attach(.agent)

        #expect(changed)

        #expect(board.frame(of: .agent) == frame)
        #expect(board.frame(of: .terminal) == nil)
    }

    @Test func settingTheSameFrameAgainChangesNothing() {
        var board = board
        let frame = WidgetFrame(x: 0, y: 0, width: 300, height: 200)
        board.setFrame(frame, of: .agent)

        let changed = board.setFrame(frame, of: .agent)

        #expect(changed == false)
    }

    @Test(arguments: [
        WidgetFrame(x: 0, y: 0, width: 0, height: 200),
        WidgetFrame(x: 0, y: 0, width: 300, height: -1),
        WidgetFrame(x: .nan, y: 0, width: 300, height: 200),
        WidgetFrame(x: 0, y: .infinity, width: 300, height: 200),
    ])
    func aFrameWithNoUsableAreaIsIgnored(frame: WidgetFrame) {
        var board = board

        let changed = board.setFrame(frame, of: .agent)

        #expect(changed == false)
        #expect(board.frame(of: .agent) == nil)
    }

    @Test func aWidgetTheTaskDoesNotHaveGetsNoFrame() {
        var board = board

        let changed = board.setFrame(WidgetFrame(x: 0, y: 0, width: 300, height: 200), of: .diff)

        #expect(changed == false)
    }

    @Test func framesSurviveASaveAndALoad() throws {
        var board = board
        board.detach(.agent)
        board.setFrame(WidgetFrame(x: -1200.5, y: 80, width: 640, height: 480), of: .agent)
        board.setFrame(WidgetFrame(x: 10, y: 10, width: 300, height: 200), of: .preview)

        let data = try JSONEncoder().encode(board)
        let loaded = try JSONDecoder().decode(WidgetBoard.self, from: data)

        #expect(loaded == board)
        #expect(String(decoding: data, as: UTF8.self).contains(#""frames":{"#))
    }

    @Test func aBoardSavedWithoutFramesLoadsWithNone() throws {
        let saved = Data(#"{"widgets":["agent","terminal"],"detached":["terminal"]}"#.utf8)

        let loaded = try JSONDecoder().decode(WidgetBoard.self, from: saved)

        #expect(loaded.widgets == [.agent, .terminal])
        #expect(loaded.detachedWidgets == [.terminal])
        #expect(loaded.frame(of: .terminal) == nil)
    }

    @Test func removingAWidgetTakesItAwayAndClosesItsWindow() {
        var board = board
        board.detach(.terminal)

        let removed = board.remove(.terminal)

        #expect(removed)
        #expect(board.widgets == [.agent, .preview])
        #expect(board.placement(of: .terminal) == nil)
        #expect(board.detachedWidgets.isEmpty)
    }

    @Test func aRemovedWidgetComesBackDockedAtItsLastFrame() throws {
        var board = board
        let frame = WidgetFrame(x: 40, y: 60, width: 700, height: 420)
        board.setFrame(frame, of: .terminal)
        board.detach(.terminal)
        board.remove(.terminal)

        board.add(.terminal)

        #expect(board.placement(of: .terminal) == .docked)
        #expect(board.frame(of: .terminal) == frame)
    }

    @Test func removingAWidgetTheTaskLacksChangesNothing() {
        var board = WidgetBoard(widgets: [.agent])

        #expect(board.remove(.terminal) == false)
        #expect(board.widgets == [.agent])
    }
}
