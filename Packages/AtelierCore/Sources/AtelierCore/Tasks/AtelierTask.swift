import Foundation

/// A unit of work: a project, its worktree and branch, the agent sessions working on it and
/// the widgets that show it.
///
/// Named so that it does not clash with Swift's `Task`.
public struct AtelierTask: Sendable, Equatable, Identifiable {
    public let id: TaskID
    public var name: String
    public var projectFolder: URL
    /// `nil` until the task is launched: an upcoming task has no worktree yet.
    public var worktree: URL?
    public var branch: String?
    /// Claude Code's session identifiers, oldest first. The last one is the current session.
    public var agentSessionIDs: [String]
    /// The task's widgets and where each one lives. A task owns at most one widget of each
    /// kind, so the kind identifies the widget within its task.
    public var widgets: WidgetBoard
    public let createdAt: Date
    public private(set) var state: TaskState
    /// When the task entered its current state. The attention queue orders by it.
    public private(set) var stateEnteredAt: Date

    public init(
        id: TaskID = TaskID(),
        name: String,
        projectFolder: URL,
        worktree: URL? = nil,
        branch: String? = nil,
        agentSessionIDs: [String] = [],
        widgets: WidgetBoard = WidgetBoard(widgets: []),
        createdAt: Date = .now,
        state: TaskState = .upcoming,
        stateEnteredAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.projectFolder = projectFolder
        self.worktree = worktree
        self.branch = branch
        self.agentSessionIDs = agentSessionIDs
        self.widgets = widgets
        self.createdAt = createdAt
        self.state = state
        self.stateEnteredAt = stateEnteredAt ?? createdAt
    }

    /// An archived task is done, and a done task is archived: whether the user archived it or
    /// its pull request was merged, it leaves the task list and keeps its journal.
    public var isArchived: Bool {
        state == .done
    }

    /// Moves the task to `state`. Returns the state it left, or `nil` when it did not move:
    /// staying in a state keeps its date, so the task keeps its place in the queue, and a done
    /// task stays done. A done task closes its widgets.
    @discardableResult
    public mutating func enter(_ state: TaskState, at date: Date) -> TaskState? {
        guard state != self.state, self.state != .done else { return nil }
        let previous = self.state
        self.state = state
        stateEnteredAt = date
        if state == .done {
            widgets.attachAll()
        }
        return previous
    }

    @discardableResult
    public mutating func archive(at date: Date) -> TaskState? {
        enter(.done, at: date)
    }
}
