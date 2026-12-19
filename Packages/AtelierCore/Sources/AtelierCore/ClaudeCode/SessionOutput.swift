/// What a running session produces, in order.
public enum SessionOutput: Sendable, Equatable {
    case message(StreamMessage)
    /// A stdout line that is not a message the decoder understands.
    case undecodableLine(String, StreamDecodingError)
    /// A line written on stderr.
    case diagnostic(String)
    /// Always the last output.
    case exited(status: Int32)
}
