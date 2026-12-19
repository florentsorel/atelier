/// Where one agent session stands.
public enum SessionStatus: Sendable, Equatable {
    /// The process is being launched.
    case starting
    /// The process is running and waits for a message.
    case ready
    case working
    /// At least one tool call waits for the user's answer.
    case needsPermission
    /// The turn ended on a question to the user.
    case waitingForAnswer(question: String)
    /// The turn ended with work to review.
    case readyForReview(summary: String)
    /// The user stopped the turn. The session goes on.
    case interrupted
    /// The turn stopped on an error. The session goes on.
    case turnFailed(reason: String)
    /// The process exited normally, or because the user stopped it.
    case ended
    case failed(exitStatus: Int32)

    public var isTerminal: Bool {
        switch self {
        case .ended, .failed: true
        default: false
        }
    }
}
