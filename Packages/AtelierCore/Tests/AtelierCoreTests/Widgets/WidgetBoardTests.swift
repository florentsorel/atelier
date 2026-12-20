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
}
