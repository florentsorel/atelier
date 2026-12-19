/// One line of Claude Code's JSON output stream, reduced to what the app uses.
public enum StreamMessage: Sendable, Equatable {
    case sessionStarted(SessionInfo)
    case assistant([AssistantBlock])
    case toolResults([ToolResult])
    case userText(String)
    case turnSummary(TurnSummary)
    case turnEnded(TurnResult)
    case permissionRequest(PermissionRequest)
    /// A control request the app does not handle. It must still be answered, or the
    /// session waits forever.
    case unsupportedControlRequest(requestID: String, subtype: String)
    case controlResponse(requestID: String, error: String?)
    case ignored(type: String, subtype: String?)
}
