/// What Claude Code reports when a session starts, and again at the start of each turn.
public struct SessionInfo: Sendable, Equatable {
    public var sessionID: String
    public var model: String?
    public var workingDirectory: String?
    public var permissionMode: String?
    public var claudeCodeVersion: String?

    public init(
        sessionID: String,
        model: String? = nil,
        workingDirectory: String? = nil,
        permissionMode: String? = nil,
        claudeCodeVersion: String? = nil
    ) {
        self.sessionID = sessionID
        self.model = model
        self.workingDirectory = workingDirectory
        self.permissionMode = permissionMode
        self.claudeCodeVersion = claudeCodeVersion
    }
}
