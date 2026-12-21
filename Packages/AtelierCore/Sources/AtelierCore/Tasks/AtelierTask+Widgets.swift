import Foundation

extension AtelierTask {
    /// Applies the rules of a task's widgets and returns whether the task changed. An upcoming
    /// task has no widget until it is launched; a launched task, one with a worktree, has its
    /// agent widget; a done task has its widgets docked, so that their windows close. A task
    /// read from an older store can break the first two rules.
    @discardableResult
    public mutating func settleWidgets() -> Bool {
        var changed = false
        if worktree != nil, widgets.add(.agent) {
            changed = true
        }
        if isArchived, widgets.attachAll().isEmpty == false {
            changed = true
        }
        return changed
    }

    /// Whether the user can move the widget into a window of its own: the task has it, it is
    /// docked, and the task is not archived.
    public func canDetach(_ widget: WidgetKind) -> Bool {
        isArchived == false && widgets.placement(of: widget) == .docked
    }

    /// Whether the task can have a terminal: it runs in the task's worktree, which an upcoming
    /// task does not have yet, and an archived task closes its widgets.
    public var canShowTerminal: Bool {
        isArchived == false && worktree != nil
    }
}
