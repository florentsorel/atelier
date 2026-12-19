/// The agent asks to use a tool. It waits until the request is answered.
public struct PermissionRequest: Sendable, Equatable, Identifiable {
    /// The control request identifier, needed to answer.
    public var id: String
    public var toolName: String
    public var input: JSONValue
    public var description: String?

    public init(id: String, toolName: String, input: JSONValue, description: String? = nil) {
        self.id = id
        self.toolName = toolName
        self.input = input
        self.description = description
    }

    /// The exact shell command, for tools that run one.
    public var command: String? {
        input["command"]?.stringValue
    }
}
