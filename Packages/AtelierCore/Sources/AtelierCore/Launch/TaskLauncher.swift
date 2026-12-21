import Foundation

/// Gets a task ready for its agent: checks its project and branch, gives it a worktree of
/// its own on the first launch, and says how to launch Claude Code in it.
public struct TaskLauncher: Sendable {
    public let git: GitClient
    public let layout: WorktreeLayout

    public init(git: GitClient, layout: WorktreeLayout) {
        self.git = git
        self.layout = layout
    }

    /// Checks a new task's project folder and branch name before the task is saved. Returns
    /// the root of the repository the folder is in, which the task keeps as its project.
    public func check(projectFolder: URL, branch: String) async throws(TaskLaunchError) -> URL {
        let repository = try await repositoryRoot(of: projectFolder)
        try await checkBranchName(branch, in: repository)
        return repository
    }

    /// Returns the task with its worktree. On the first launch this runs `git worktree add`,
    /// on the task's branch, which is created from the repository's current commit if it
    /// does not exist yet. Later launches reuse the worktree.
    ///
    /// A first launch can be cut short after Git made the worktree but before the task kept
    /// it, by a crash or a quit. Git then refuses a second worktree of the branch, so a
    /// worktree of that branch already in the app's folder is taken as the task's own.
    public func prepareWorktree(for task: AtelierTask) async throws(TaskLaunchError) -> AtelierTask {
        if let worktree = task.worktree {
            guard FileManager.default.fileExists(atPath: worktree.path(percentEncoded: false)) else {
                throw .worktreeMissing(path: worktree.path(percentEncoded: false))
            }
            return task
        }
        guard let branch = task.branch, branch.isEmpty == false else { throw .noBranch }

        let repository = try await repositoryRoot(of: task.projectFolder)
        try await checkBranchName(branch, in: repository)
        var prepared = task
        if let existing = try await worktreeInAppFolder(of: branch, in: repository) {
            prepared.worktree = existing
            return prepared
        }
        let exists = try await branchExists(branch, in: repository)
        let folder = layout.folder(repository: repository, branch: branch, taskID: task.id) { url in
            FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
        }
        let addition = WorktreeAddition(path: folder, branch: branch, createsBranch: exists == false)
        let parent = folder.deletingLastPathComponent()
        do {
            try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        } catch {
            throw .cannotCreateFolder(path: parent.path(percentEncoded: false), reason: error.localizedDescription)
        }
        do {
            try await git.check(addition.arguments, in: repository)
        } catch {
            throw .git(error)
        }

        prepared.worktree = folder
        return prepared
    }

    /// How to launch Claude Code for a task whose worktree is ready. A task that already had
    /// a session continues it, so that the agent keeps its earlier conversation, unless
    /// `continuesConversation` is false: Claude Code may no longer have that conversation.
    public func sessionConfiguration(
        for task: AtelierTask,
        executable: URL,
        leadingArguments: [String] = [],
        environment: [String: String]?,
        continuesConversation: Bool = true
    ) throws(TaskLaunchError) -> ClaudeCodeConfiguration {
        guard let worktree = task.worktree else { throw .worktreeMissing(path: "") }
        return ClaudeCodeConfiguration(
            executable: executable,
            leadingArguments: leadingArguments,
            workingDirectory: worktree,
            environment: environment,
            resumeSessionID: continuesConversation ? task.agentSessionIDs.last : nil
        )
    }

    private func repositoryRoot(of folder: URL) async throws(TaskLaunchError) -> URL {
        let output: GitOutput
        do {
            output = try await git.run(["rev-parse", "--show-toplevel"], in: folder)
        } catch {
            throw .git(error)
        }
        let path = output.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard output.status == 0, path.isEmpty == false else {
            throw .notARepository(
                folder: folder.path(percentEncoded: false),
                message: output.standardError.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
        return URL(filePath: path, directoryHint: .isDirectory)
    }

    private func checkBranchName(_ branch: String, in repository: URL) async throws(TaskLaunchError) {
        guard branch.isEmpty == false else { throw .invalidBranchName(branch) }
        let output: GitOutput
        do {
            output = try await git.run(["check-ref-format", "--branch", branch], in: repository)
        } catch {
            throw .git(error)
        }
        guard output.status == 0 else { throw .invalidBranchName(branch) }
    }

    private func worktreeInAppFolder(of branch: String, in repository: URL) async throws(TaskLaunchError) -> URL? {
        let listing: String
        do {
            listing = try await git.check(WorktreeListing.arguments, in: repository)
        } catch {
            throw .git(error)
        }
        return WorktreeListing.parse(listing)
            .first { $0.branch == branch && layout.contains($0.path) }?
            .path
    }

    private func branchExists(_ branch: String, in repository: URL) async throws(TaskLaunchError) -> Bool {
        let output: GitOutput
        do {
            output = try await git.run(["show-ref", "--verify", "--quiet", "refs/heads/\(branch)"], in: repository)
        } catch {
            throw .git(error)
        }
        return output.status == 0
    }
}
