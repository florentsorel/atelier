import AtelierCore
import Foundation
import Testing

struct WidgetWindowPlanTests {
    private let project = URL(filePath: "/tmp/project", directoryHint: .isDirectory)

    private func task(_ name: String, detached: [WidgetKind] = [], state: TaskState = .running) -> AtelierTask {
        var board = WidgetBoard(widgets: [.agent, .terminal])
        for kind in detached {
            board.detach(kind)
        }
        return AtelierTask(name: name, projectFolder: project, widgets: board, state: state)
    }

    @Test func noDetachedWidgetWantsNoWindow() {
        let plan = WidgetWindowPlan(tasks: [task("a"), task("b")], open: [])

        #expect(plan.toOpen.isEmpty)
        #expect(plan.toClose.isEmpty)
        #expect(plan.toKeep.isEmpty)
    }

    @Test func everyDetachedWidgetGetsAWindowInTheOrderOfTheTasks() {
        let first = task("a", detached: [.terminal, .agent])
        let second = task("b", detached: [.agent])

        let plan = WidgetWindowPlan(tasks: [first, second], open: [])

        #expect(plan.toOpen == [
            WidgetKey(taskID: first.id, kind: .agent),
            WidgetKey(taskID: first.id, kind: .terminal),
            WidgetKey(taskID: second.id, kind: .agent),
        ])
    }

    @Test func anOpenWindowIsKeptAndNotOpenedAgain() {
        let detached = task("a", detached: [.agent])
        let key = WidgetKey(taskID: detached.id, kind: .agent)

        let plan = WidgetWindowPlan(tasks: [detached], open: [key])

        #expect(plan.toKeep == [key])
        #expect(plan.toOpen.isEmpty)
        #expect(plan.toClose.isEmpty)
    }

    @Test func anAttachedWidgetClosesItsWindow() {
        let docked = task("a")
        let key = WidgetKey(taskID: docked.id, kind: .agent)

        let plan = WidgetWindowPlan(tasks: [docked], open: [key])

        #expect(plan.toClose == [key])
    }

    @Test func anArchivedTaskWantsNoWindow() {
        let archived = task("a", detached: [.agent], state: .done)
        let key = WidgetKey(taskID: archived.id, kind: .agent)

        let plan = WidgetWindowPlan(tasks: [archived], open: [key])

        #expect(plan.toClose == [key])
        #expect(plan.toOpen.isEmpty)
    }

    @Test func aRemovedTaskClosesItsWindows() {
        let key = WidgetKey(taskID: TaskID(), kind: .agent)

        let plan = WidgetWindowPlan(tasks: [], open: [key])

        #expect(plan.toClose == [key])
    }
}
