import Foundation

/// One item of a conversation with an agent.
public struct TranscriptEntry: Sendable, Identifiable, Equatable {
    public enum Kind: Sendable, Equatable {
        case user(String)
        case assistant(String)
        /// A tool call, with its result once the agent has it.
        case tool(ToolUse, result: ToolResult?)
        case permissionAnswered(PermissionRequest, allowed: Bool)
        case notice(String)
    }

    public let id: UUID
    public var kind: Kind

    public init(id: UUID = UUID(), kind: Kind) {
        self.id = id
        self.kind = kind
    }
}
