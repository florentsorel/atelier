/// The tasks that need the user, in the order the user should handle them. Tasks that entered
/// their state at the same instant keep the order they were given in.
public struct AttentionQueue: Sendable, Equatable {
    public let tasks: [AtelierTask]

    public init(from tasks: some Sequence<AtelierTask>) {
        self.tasks = tasks
            .enumerated()
            .compactMap { offset, task in
                Self.priority(of: task).map { (task: task, priority: $0, offset: offset) }
            }
            .sorted { lhs, rhs in
                if lhs.priority != rhs.priority {
                    return lhs.priority < rhs.priority
                }
                if lhs.task.stateEnteredAt != rhs.task.stateEnteredAt {
                    return lhs.task.stateEnteredAt < rhs.task.stateEnteredAt
                }
                return lhs.offset < rhs.offset
            }
            .map(\.task)
    }

    /// The task to handle next.
    public var next: AtelierTask? {
        tasks.first
    }

    /// The task to go to from `current`: the one after it in the queue, back to the head after
    /// the last. When `current` is not in the queue, or the user is not looking at a task,
    /// the head comes first, because it is the one that waits the most.
    public func next(after current: TaskID?) -> AtelierTask? {
        guard let current, let index = tasks.firstIndex(where: { $0.id == current }) else {
            return next
        }
        return tasks[(index + 1) % tasks.count]
    }

    /// Lower comes first, `nil` keeps the task out of the queue.
    ///
    /// Permissions come first: the agent is blocked in the middle of its turn until the user
    /// answers, and the request may be risky (a shell command, a file write), so it is best
    /// judged while its context is fresh. Questions come next: the turn is over, but the agent
    /// cannot go on without an answer. Reviews follow, because finished work waits without
    /// blocking anything. Failed tasks come last: their session has already stopped, so waiting
    /// costs nothing more, but the user still has to relaunch or archive them.
    static func priority(of task: AtelierTask) -> Int? {
        switch task.state {
        case .permission: 0
        case .waiting: 1
        case .review: 2
        case .failed: 3
        case .upcoming, .running, .done: nil
        }
    }
}
