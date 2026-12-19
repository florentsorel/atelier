/// A tool call made by the agent, with its exact input.
public struct ToolUse: Sendable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var input: JSONValue

    public init(id: String, name: String, input: JSONValue) {
        self.id = id
        self.name = name
        self.input = input
    }
}
