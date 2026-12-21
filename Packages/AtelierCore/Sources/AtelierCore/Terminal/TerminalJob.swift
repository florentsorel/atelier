/// A command the user runs in a terminal: closing the terminal or quitting would stop it.
public struct TerminalJob: Sendable, Equatable {
    public var processGroup: Int32
    /// The command's name, such as `npm`, when the process that leads its group still runs.
    public var name: String?
    /// Whether the command runs in front of the shell and gets what the user types. Others
    /// were started in the background, such as `npm run dev &`.
    public var isInFront: Bool

    public init(processGroup: Int32, name: String?, isInFront: Bool) {
        self.processGroup = processGroup
        self.name = name
        self.isInFront = isInFront
    }
}
