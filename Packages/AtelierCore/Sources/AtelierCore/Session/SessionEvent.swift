/// Something that changes a session's state: a message from Claude Code, or an action
/// of the app.
public enum SessionEvent: Sendable, Equatable {
    /// The process is running. Claude Code only reports its session after the first
    /// message, so the session is ready from here.
    case launched
    case received(StreamMessage)
    case sentMessage
    case answeredPermission(requestID: String)
    case requestedInterrupt
    /// The user ends the session. Its exit is then not a failure, whatever its status.
    case requestedStop
    case exited(status: Int32)
}
