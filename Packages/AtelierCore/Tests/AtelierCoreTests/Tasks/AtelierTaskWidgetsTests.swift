import AtelierCore
import Foundation
import Testing

struct AtelierTaskWidgetsTests {
    private let project = URL(filePath: "/tmp/project", directoryHint: .isDirectory)
    private let worktree = URL(filePath: "/tmp/Worktrees/project/feat-x", directoryHint: .isDirectory)

    @Test func anUpcomingTaskHasNoWidget() {
        var task = AtelierTask(name: "x", projectFolder: project)

        let changed = task.settleWidgets()

        #expect(changed == false)
        #expect(task.widgets.widgets.isEmpty)
        #expect(task.canDetach(.agent) == false)
    }

    @Test func aTaskWithAWorktreeButNoWidgetGetsItsAgentWidget() {
        var task = AtelierTask(name: "x", projectFolder: project, worktree: worktree)

        let changed = task.settleWidgets()

        #expect(changed)
        #expect(task.widgets.placement(of: .agent) == .docked)
        #expect(task.canDetach(.agent))
    }

    @Test func settlingASettledTaskChangesNothing() {
        var task = AtelierTask(name: "x", projectFolder: project, worktree: worktree)
        task.settleWidgets()
        task.widgets.detach(.agent)

        let changed = task.settleWidgets()

        #expect(changed == false)
        #expect(task.widgets.placement(of: .agent) == .detached)
    }

    @Test func archivingDocksTheWidgetsAndKeepsTheirFrames() {
        var task = AtelierTask(name: "x", projectFolder: project, worktree: worktree)
        task.settleWidgets()
        task.widgets.detach(.agent)
        let frame = WidgetFrame(x: 10, y: 20, width: 500, height: 400)
        task.widgets.setFrame(frame, of: .agent)

        _ = task.move(to: .done, at: .now)

        #expect(task.widgets.detachedWidgets.isEmpty)
        #expect(task.widgets.frame(of: .agent) == frame)
        #expect(task.canDetach(.agent) == false)
    }

    @Test func aDoneTaskReadWithADetachedWidgetIsDocked() {
        var widgets = WidgetBoard(widgets: [.agent])
        widgets.detach(.agent)
        var task = AtelierTask(name: "x", projectFolder: project, worktree: worktree, widgets: widgets, state: .done)

        let changed = task.settleWidgets()

        #expect(changed)
        #expect(task.widgets.placement(of: .agent) == .docked)
    }

    @Test func aDetachedWidgetCannotBeDetachedAgain() {
        var task = AtelierTask(name: "x", projectFolder: project, worktree: worktree)
        task.settleWidgets()
        task.widgets.detach(.agent)

        #expect(task.canDetach(.agent) == false)
    }

    @Test func onlyALaunchedTaskThatIsNotArchivedCanShowATerminal() {
        var launched = AtelierTask(name: "x", projectFolder: project, worktree: worktree)
        let upcoming = AtelierTask(name: "y", projectFolder: project)

        #expect(launched.canShowTerminal)
        #expect(upcoming.canShowTerminal == false)

        _ = launched.move(to: .done, at: .now)

        #expect(launched.canShowTerminal == false)
    }

    @Test func settlingKeepsATerminalTheUserOpened() {
        var task = AtelierTask(name: "x", projectFolder: project, worktree: worktree)
        task.settleWidgets()
        task.widgets.add(.terminal)
        task.widgets.detach(.terminal)

        let changed = task.settleWidgets()

        #expect(changed == false)
        #expect(task.widgets.placement(of: .terminal) == .detached)
    }
}
