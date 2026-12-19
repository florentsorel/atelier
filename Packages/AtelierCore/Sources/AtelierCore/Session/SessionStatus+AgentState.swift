extension SessionStatus {
    /// The state shown for this session, or `nil` when it asks nothing of the user and
    /// is not working: ready for a first message, interrupted by the user, or ended.
    public var agentState: AgentState? {
        switch self {
        case .starting, .working: .running
        case .needsPermission: .permission
        case .waitingForAnswer: .waiting
        case .readyForReview: .review
        case .turnFailed, .failed: .error
        case .ready, .interrupted, .ended: nil
        }
    }
}
