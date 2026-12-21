public enum TaskLaunchError: Error, Equatable {
    case gitNotFound
    case claudeNotFound
    /// The folder is not inside a Git repository. The message is Git's own.
    case notARepository(folder: String, message: String)
    case invalidBranchName(String)
    /// The task has no branch to check out.
    case noBranch
    /// The task's worktree was removed outside the app.
    case worktreeMissing(path: String)
    /// The folder that holds the task's worktree could not be created.
    case cannotCreateFolder(path: String, reason: String)
    case git(GitError)
    case session(ClaudeCodeSessionError)
}
