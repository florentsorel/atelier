@testable import AtelierCore
import Foundation
import Testing

struct AtelierTaskLaunchTests {
    private let worktree = URL(filePath: "/tmp/Worktrees/project/feat-x", directoryHint: .isDirectory)

    private func launchStarted(from task: AtelierTask) -> AtelierTask {
        var prepared = task
        prepared.worktree = worktree
        return prepared
    }

    @Test func theTaskTakesTheWorktreeItsLaunchPrepared() throws {
        let task = AtelierTask(name: "x", projectFolder: URL(filePath: "/tmp/project"), branch: "feat/x")

        let current = try #require(task.adoptingWorktree(of: launchStarted(from: task)))

        #expect(current.worktree == worktree)
    }

    @Test func aLaunchedTaskGetsItsAgentWidgetDocked() throws {
        let task = AtelierTask(name: "x", projectFolder: URL(filePath: "/tmp/project"), branch: "feat/x")
        #expect(task.widgets.widgets.isEmpty)

        let current = try #require(task.adoptingWorktree(of: launchStarted(from: task)))

        #expect(current.widgets.placement(of: .agent) == .docked)
    }

    @Test func relaunchingKeepsTheAgentWidgetWhereItIs() throws {
        var task = AtelierTask(name: "x", projectFolder: URL(filePath: "/tmp/project"), worktree: worktree, branch: "feat/x")
        task.settleWidgets()
        task.widgets.detach(.agent)

        let current = try #require(task.adoptingWorktree(of: launchStarted(from: task)))

        #expect(current.widgets.placement(of: .agent) == .detached)
    }

    @Test func changesMadeDuringTheLaunchAreKept() throws {
        let task = AtelierTask(name: "x", projectFolder: URL(filePath: "/tmp/project"), branch: "feat/x")
        let prepared = launchStarted(from: task)
        var changed = task
        changed.name = "renamed"
        changed.agentSessionIDs = ["s-1"]

        let current = try #require(changed.adoptingWorktree(of: prepared))

        #expect(current.name == "renamed")
        #expect(current.agentSessionIDs == ["s-1"])
        #expect(current.worktree == worktree)
    }

    @Test func aTaskArchivedDuringItsLaunchEndsTheLaunch() {
        let task = AtelierTask(name: "x", projectFolder: URL(filePath: "/tmp/project"), branch: "feat/x")
        let prepared = launchStarted(from: task)
        var archived = task
        _ = archived.move(to: .done, at: .now)

        #expect(archived.isLaunchable == false)
        #expect(archived.adoptingWorktree(of: prepared) == nil)
    }

    @Test func anotherTasksWorktreeIsNotTaken() {
        let task = AtelierTask(name: "x", projectFolder: URL(filePath: "/tmp/project"), branch: "feat/x")
        let other = AtelierTask(name: "y", projectFolder: URL(filePath: "/tmp/project"), branch: "feat/y")

        #expect(task.adoptingWorktree(of: launchStarted(from: other)) == nil)
    }
}
