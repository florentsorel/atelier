/// The outcome of a tool call, as the agent receives it.
public struct ToolResult: Sendable, Equatable {
    public var toolUseID: String
    public var text: String
    public var isError: Bool

    public init(toolUseID: String, text: String, isError: Bool) {
        self.toolUseID = toolUseID
        self.text = text
        self.isError = isError
    }
}
