/// Something worth keeping in a task's history.
///
/// Stored as JSON with the synthesized coding: renaming a case or one of its labels makes
/// the journals already written unreadable, and a new case needs a new schema version.
public enum JournalEvent: Sendable, Equatable, Codable {
    case stateChanged(from: TaskState, to: TaskState)
    case messageSent(text: String)
    /// The exact command is kept, because it is what the user allowed or denied.
    case permissionDecided(toolName: String, command: String?, decision: PermissionDecision)
}
