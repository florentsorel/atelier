import AtelierCore
import Foundation

/// One line of the session lab's transcript.
struct TranscriptEntry: Identifiable, Equatable {
    enum Kind: Equatable {
        case user(String)
        case assistant(String)
        case toolUse(ToolUse)
        case toolResult(ToolResult)
        case permissionAnswered(PermissionRequest, allowed: Bool)
        case notice(String)
    }

    let id = UUID()
    let kind: Kind
}
