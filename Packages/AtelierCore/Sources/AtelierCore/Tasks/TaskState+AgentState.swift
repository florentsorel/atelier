extension TaskState {
    public init(_ agentState: AgentState) {
        self = switch agentState {
        case .upcoming: .upcoming
        case .running: .running
        case .permission: .permission
        case .waiting: .waiting
        case .review: .review
        case .done: .done
        case .error: .failed
        }
    }
}

extension AgentState {
    /// The state shown for a task, with the design system's names.
    public init(_ taskState: TaskState) {
        self = switch taskState {
        case .upcoming: .upcoming
        case .running: .running
        case .permission: .permission
        case .waiting: .waiting
        case .review: .review
        case .done: .done
        case .failed: .error
        }
    }
}
