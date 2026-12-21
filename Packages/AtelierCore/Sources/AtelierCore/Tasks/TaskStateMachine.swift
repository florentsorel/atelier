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
            state = Self.state(after: session.status, from: state)
        }
        return state
    }

    static func state(after status: SessionStatus, from current: TaskState) -> TaskState {
        switch status {
        case .starting, .ready:
            // Launching a session asks nothing of the agent yet: the task leaves its state on
            // the first turn.
            current
        case .interrupted:
            // The user stopped the turn. The agent now waits for their next instruction, so
            // the task waits for them instead of showing work that is not happening.
            .waiting
        case .ended:
            // A session that exits normally or on the user's request keeps a question, a
            // review or a failure for the user. Work cut short waits for them, as above.
            current == .running || current == .permission ? .waiting : current
        case .working, .needsPermission, .waitingForAnswer, .readyForReview, .turnFailed, .failed:
            status.agentState.map(TaskState.init) ?? current
        }
    }
}
