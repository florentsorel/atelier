/// How a terminal's shell ended.
public enum TerminalEnding: Sendable, Equatable {
    case exited(status: Int32)
    case signaled(Int32)
    /// The shell is gone, but its status could not be read.
    case lost

    /// Reads a raw status from `waitpid`.
    init(waitStatus status: Int32) {
        // A status whose low seven bits are zero is a normal exit; the code is in the next byte.
        let signal = status & 0x7F
        self = signal == 0 ? .exited(status: (status >> 8) & 0xFF) : .signaled(signal)
    }
}
