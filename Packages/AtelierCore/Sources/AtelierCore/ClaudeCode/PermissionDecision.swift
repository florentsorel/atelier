public enum PermissionDecision: Sendable, Equatable, Codable {
    case allow
    /// The reason is passed to the agent as the tool's result.
    case deny(reason: String)
}
