/// Derives a task's state from what happens to its current agent session and to the task.
///
/// It drives one session. When the task starts a new session, start a new machine from the
/// task's state.
public struct TaskStateMachine: Sendable, Equatable {
    public private(set) var state: TaskState
    public private(set) var session: SessionState

    public init(state: TaskState = .upcoming, session: SessionState = SessionState()) {
        self.state = state
        self.session = session
    }

    @discardableResult
    public mutating func apply(_ event: TaskEvent) -> TaskState {
        guard state != .done else { return state }

        switch event {
        case .archived, .pullRequestMerged:
            state = .done
        case .session(let sessionEvent):
            session.apply(sessionEvent)
            state = Self.state(after: session.status, stopRequested: session.stopRequested, from: state)
        }
        return state
    }

    static func state(after status: SessionStatus, stopRequested: Bool, from current: TaskState) -> TaskState {
        switch status {
        case .starting, .ready:
            // Launching a session asks nothing of the agent yet: the task leaves its state on
            // the first turn.
            current
        case .interrupted:
            // The user ended the turn. It asks no question, and its partial work is there to
            // look at.
            .review
        case .ended:
            switch current {
            case .running, .permission:
                // Work cut short by the user is reviewed like an interrupted turn. Cut short
                // without being asked, even with a clean exit, the session did not finish.
                stopRequested ? .review : .failed
            case .upcoming, .waiting, .review, .done, .failed:
                current
            }
        case .working, .needsPermission, .waitingForAnswer, .readyForReview, .turnFailed, .failed:
            status.agentState.map(TaskState.init) ?? current
        }
    }
}
