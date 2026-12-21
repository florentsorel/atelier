public enum GitError: Error, Equatable {
    case launchFailed(executable: String, reason: String)
    /// Git ran and refused. The message is Git's own, as the user would read it in a terminal.
    case failed(command: String, status: Int32, message: String)
}
