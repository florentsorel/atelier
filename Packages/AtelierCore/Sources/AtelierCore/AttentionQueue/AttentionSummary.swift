/// What the attention panel and the menu bar item say about all the tasks at once.
public struct AttentionSummary: Sendable, Equatable {
    public let queue: AttentionQueue
    /// Tasks whose agent works without the user, oldest first. They join the queue only when
    /// they need the user.
    public let working: [AtelierTask]

    public init(tasks: [AtelierTask]) {
        queue = AttentionQueue(from: tasks)
        working = tasks
            .filter { $0.state == .running }
            .sorted { $0.createdAt < $1.createdAt }
    }

    public var waitingCount: Int {
        queue.tasks.count
    }

    /// The state the menu bar item draws: the one of the task to handle next, the most
    /// urgent in the queue.
    public var mostUrgentState: TaskState? {
        queue.next?.state
    }
}
