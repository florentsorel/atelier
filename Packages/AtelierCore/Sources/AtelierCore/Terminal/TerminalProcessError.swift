/// Why a terminal could not start its shell.
public enum TerminalProcessError: Error, Sendable, Equatable {
    /// The system had no pseudo-terminal to give. `code` is the `errno` value.
    case noPseudoTerminal(code: Int32)
    /// The shell could not be started, for example because it or the folder is missing.
    case cannotStart(shell: String, directory: String, code: Int32)
    /// The process already ran a shell; a new one needs a new process.
    case alreadyStarted
    /// The terminal was ended before its shell started, so it starts none.
    case endedBeforeStart
}
