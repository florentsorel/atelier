/// Where a task stands. A task is always in exactly one state.
///
/// The raw values are stored on disk: never change an existing one. A new case needs a new
/// schema version, so that an older Atelier refuses the file instead of skipping every task
/// in the new state.
public enum TaskState: String, Sendable, Codable, CaseIterable {
    /// Noted for later. Nothing runs and the task has no widgets yet.
    case upcoming
    case running
    /// The agent waits for the user to allow or deny a tool call.
    case permission
    /// The turn ended on a question to the user.
    case waiting
    /// The turn ended with changes the user has not reviewed.
    case review
    /// Archived by the user, or its pull request was merged.
    case done
    /// The session stopped without finishing.
    case failed
}
