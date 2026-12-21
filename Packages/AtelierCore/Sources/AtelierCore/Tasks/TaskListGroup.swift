/// A group of the task list, in the order the list shows them.
public enum TaskListGroup: Sendable, Hashable, CaseIterable {
    /// Permissions and questions: the agent cannot go on without the user.
    case needsYou
    case running
    case review
    case failed
    case upcoming

    public init?(_ state: TaskState) {
        switch state {
        case .permission, .waiting: self = .needsYou
        case .running: self = .running
        case .review: self = .review
        case .failed: self = .failed
        case .upcoming: self = .upcoming
        case .done: return nil
        }
    }

    /// The tasks of each group that has any, in list order. Archived tasks are left out.
    ///
    /// Groups that need the user list their tasks as the attention queue does, so that the
    /// list and the queue agree on what comes next. Running and upcoming tasks keep the order
    /// they were created in, so that they do not move while the user looks at them.
    public static func grouped(_ tasks: [AtelierTask]) -> [TaskListSection] {
        let queue = AttentionQueue(from: tasks).tasks
        return allCases.compactMap { group in
            let source = group.followsTheQueue ? queue : tasks.sorted { $0.createdAt < $1.createdAt }
            let members = source.filter { TaskListGroup($0.state) == group }
            return members.isEmpty ? nil : TaskListSection(group: group, tasks: members)
        }
    }

    private var followsTheQueue: Bool {
        switch self {
        case .needsYou, .review, .failed: true
        case .running, .upcoming: false
        }
    }
}

/// One group of the task list with its tasks.
public struct TaskListSection: Sendable, Equatable, Identifiable {
    public let group: TaskListGroup
    public let tasks: [AtelierTask]

    public var id: TaskListGroup { group }
}
