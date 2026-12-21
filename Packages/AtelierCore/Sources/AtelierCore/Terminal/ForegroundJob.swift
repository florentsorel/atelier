/// A command the user runs in a terminal, in front of its shell: quitting or closing the
/// terminal would stop it.
public struct ForegroundJob: Sendable, Equatable {
    public var processGroup: Int32
    /// The command's name, such as `npm`, when the process that leads its group still runs.
    public var name: String?

    public init(processGroup: Int32, name: String?) {
        self.processGroup = processGroup
        self.name = name
    }
}
