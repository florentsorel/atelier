@testable import AtelierCore
import Foundation
import Testing

@Suite(.tags(.process), .timeLimit(.minutes(1)))
struct TaskLauncherTests {
    private func launcher(for scratch: ScratchRepository) -> TaskLauncher {
        TaskLauncher(git: scratch.git, layout: WorktreeLayout(root: scratch.worktrees))
    }

    @Test func checkReturnsTheRepositoryRootOfASubfolder() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }
        let subfolder = scratch.repository.appending(path: "Sources", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: subfolder, withIntermediateDirectories: true)

        let root = try await launcher(for: scratch).check(projectFolder: subfolder, branch: "feat/passkeys")

        #expect(root.standardizedFileURL == scratch.repository.standardizedFileURL)
    }

    @Test func checkRefusesAFolderOutsideARepository() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }

        await #expect {
            try await launcher(for: scratch).check(projectFolder: scratch.folder, branch: "main")
        } throws: { error in
            guard case TaskLaunchError.notARepository = error else { return false }
            return true
        }
    }

    @Test(arguments: ["", "has space", "two..dots", "-dash", "ends.lock"])
    func checkRefusesAnInvalidBranchName(_ branch: String) async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }

        await #expect(throws: TaskLaunchError.invalidBranchName(branch)) {
            try await launcher(for: scratch).check(projectFolder: scratch.repository, branch: branch)
        }
    }

    @Test func firstLaunchCreatesTheBranchInAWorktree() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }
        let task = AtelierTask(name: "passkeys", projectFolder: scratch.repository, branch: "feat/passkeys")

        let prepared = try await launcher(for: scratch).prepareWorktree(for: task)

        let worktree = try #require(prepared.worktree)
        #expect(worktree.standardizedFileURL == scratch.worktrees.appending(path: "project/feat-passkeys").standardizedFileURL)
        #expect(try await scratch.currentBranch(in: worktree) == "feat/passkeys")
        #expect(try await scratch.branches().contains("feat/passkeys"))
        #expect(try await scratch.currentBranch(in: scratch.repository) == "main")
    }

    @Test func firstLaunchChecksOutAnExistingBranch() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }
        try await scratch.git.check(["branch", "fix-login"], in: scratch.repository)
        let task = AtelierTask(name: "login", projectFolder: scratch.repository, branch: "fix-login")

        let prepared = try await launcher(for: scratch).prepareWorktree(for: task)

        #expect(try await scratch.currentBranch(in: #require(prepared.worktree)) == "fix-login")
    }

    @Test func laterLaunchesReuseTheWorktree() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }
        let launcher = launcher(for: scratch)
        let prepared = try await launcher.prepareWorktree(
            for: AtelierTask(name: "passkeys", projectFolder: scratch.repository, branch: "feat/passkeys")
        )

        let again = try await launcher.prepareWorktree(for: prepared)

        #expect(again == prepared)
    }

    @Test func aWorktreeLeftByAnInterruptedLaunchIsReused() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }
        let launcher = launcher(for: scratch)
        let task = AtelierTask(name: "passkeys", projectFolder: scratch.repository, branch: "feat/passkeys")
        let firstLaunch = try await launcher.prepareWorktree(for: task)

        let relaunch = try await launcher.prepareWorktree(for: task)

        #expect(relaunch.worktree?.standardizedFileURL == firstLaunch.worktree?.standardizedFileURL)
        #expect(try await scratch.currentBranch(in: #require(relaunch.worktree)) == "feat/passkeys")
    }

    @Test func aWorktreeOutsideTheAppFolderIsNotTaken() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }
        let elsewhere = scratch.folder.appending(path: "elsewhere", directoryHint: .isDirectory)
        try await scratch.git.check(["worktree", "add", "-b", "feat/passkeys", "--", elsewhere.path(percentEncoded: false)], in: scratch.repository)
        let task = AtelierTask(name: "passkeys", projectFolder: scratch.repository, branch: "feat/passkeys")

        await #expect {
            try await launcher(for: scratch).prepareWorktree(for: task)
        } throws: { error in
            guard case TaskLaunchError.git(.failed) = error else { return false }
            return true
        }
    }

    @Test func aFolderThatCannotBeCreatedIsReportedAsSuch() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }
        let blocked = scratch.folder.appending(path: "blocked")
        try Data().write(to: blocked)
        let launcher = TaskLauncher(git: scratch.git, layout: WorktreeLayout(root: blocked))
        let task = AtelierTask(name: "passkeys", projectFolder: scratch.repository, branch: "feat/passkeys")

        await #expect {
            try await launcher.prepareWorktree(for: task)
        } throws: { error in
            guard case TaskLaunchError.cannotCreateFolder(let path, _) = error else { return false }
            return path.hasPrefix(blocked.path(percentEncoded: false))
        }
    }

    @Test func aRemovedWorktreeIsReported() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }
        let gone = scratch.worktrees.appending(path: "project/gone", directoryHint: .isDirectory)
        let task = AtelierTask(name: "gone", projectFolder: scratch.repository, worktree: gone, branch: "gone")

        await #expect(throws: TaskLaunchError.worktreeMissing(path: gone.path(percentEncoded: false))) {
            try await launcher(for: scratch).prepareWorktree(for: task)
        }
    }

    @Test func aBranchCheckedOutElsewhereFailsWithGitsMessage() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }
        let task = AtelierTask(name: "main", projectFolder: scratch.repository, branch: "main")

        await #expect {
            try await launcher(for: scratch).prepareWorktree(for: task)
        } throws: { error in
            guard case TaskLaunchError.git(.failed(_, _, let message)) = error else { return false }
            return message.contains("main")
        }
    }

    @Test func aTaskWithoutBranchCannotLaunch() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }

        await #expect(throws: TaskLaunchError.noBranch) {
            try await launcher(for: scratch).prepareWorktree(for: AtelierTask(name: "x", projectFolder: scratch.repository))
        }
    }

    @Test func theSessionRunsInTheWorktreeAndResumesTheLastSession() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }
        let worktree = scratch.worktrees.appending(path: "project/x", directoryHint: .isDirectory)
        let task = AtelierTask(
            name: "x",
            projectFolder: scratch.repository,
            worktree: worktree,
            branch: "x",
            agentSessionIDs: ["first", "second"]
        )

        let configuration = try launcher(for: scratch).sessionConfiguration(
            for: task,
            executable: URL(filePath: "/bin/claude"),
            environment: ["PATH": "/bin"]
        )

        #expect(configuration.workingDirectory == worktree)
        #expect(configuration.environment == ["PATH": "/bin"])
        #expect(configuration.arguments.suffix(2) == ["--resume", "second"])
    }

    @Test func aFirstSessionStartsAfresh() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }
        let task = AtelierTask(name: "x", projectFolder: scratch.repository, worktree: scratch.repository, branch: "x")

        let configuration = try launcher(for: scratch).sessionConfiguration(
            for: task,
            executable: URL(filePath: "/bin/claude"),
            environment: nil
        )

        #expect(configuration.arguments.contains("--resume") == false)
    }

    @Test func aNewConversationDoesNotResume() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }
        let task = AtelierTask(
            name: "x",
            projectFolder: scratch.repository,
            worktree: scratch.repository,
            branch: "x",
            agentSessionIDs: ["gone"]
        )

        let configuration = try launcher(for: scratch).sessionConfiguration(
            for: task,
            executable: URL(filePath: "/bin/claude"),
            environment: nil,
            continuesConversation: false
        )

        #expect(configuration.resumeSessionID == nil)
        #expect(configuration.arguments.contains("--resume") == false)
    }

    @Test func launchingRunsTheAgentInTheNewWorktree() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }
        let script = try #require(Bundle.module.url(forResource: "fake-claude", withExtension: "sh", subdirectory: "Fixtures"))
        let launcher = launcher(for: scratch)
        var task = AtelierTask(name: "passkeys", projectFolder: scratch.repository, branch: "feat/passkeys")

        task = try await launcher.prepareWorktree(for: task)
        let session = ClaudeCodeSession(configuration: try launcher.sessionConfiguration(
            for: task,
            executable: URL(filePath: "/bin/sh"),
            leadingArguments: [script.path(percentEncoded: false)],
            environment: nil
        ))
        var machine = TaskStateMachine(state: task.state)
        try await session.start()
        machine.apply(.session(.launched))
        try await session.send("Say hello")
        machine.apply(.session(.sentMessage))
        #expect(task.move(to: machine.state, at: .now)?.event == .stateChanged(from: .upcoming, to: .running))

        for await output in session.output {
            guard case .message(let message) = output else { continue }
            machine.apply(.session(.received(message)))
            if machine.state == .permission { break }
        }
        #expect(machine.session.pendingPermissions.first?.command == "echo hello")
        machine.apply(.session(.requestedStop))
        await session.terminate()
        for await output in session.output {
            if case .exited(let status) = output {
                machine.apply(.session(.exited(status: status)))
            }
        }
        #expect(machine.state == .review)
    }
}
