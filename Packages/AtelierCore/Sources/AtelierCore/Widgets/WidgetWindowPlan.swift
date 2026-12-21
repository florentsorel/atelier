/// What to do with the windows of detached widgets so that they match the tasks' boards: every
/// detached widget of a task in the list has a window of its own, and no other widget has one.
/// Whoever changed a board (a menu, an archive, a relaunch), the windows follow.
public struct WidgetWindowPlan: Equatable, Sendable {
    /// Windows of widgets that were attached again, or whose task was archived or removed.
    public var toClose: Set<WidgetKey>
    /// Widgets that are detached and have no window yet, in the order of the tasks.
    public var toOpen: [WidgetKey]
    /// Widgets that are detached and already have their window, in the order of the tasks.
    public var toKeep: [WidgetKey]

    public init(tasks: [AtelierTask], open: Set<WidgetKey>) {
        let wanted = Self.wanted(in: tasks)
        let wantedSet = Set(wanted)
        toClose = open.subtracting(wantedSet)
        toOpen = wanted.filter { open.contains($0) == false }
        toKeep = wanted.filter { open.contains($0) }
    }

    /// The widgets that want a window of their own. An archived task closes its widgets.
    public static func wanted(in tasks: [AtelierTask]) -> [WidgetKey] {
        tasks
            .filter { $0.isArchived == false }
            .flatMap { task in task.widgets.detachedWidgets.map { WidgetKey(taskID: task.id, kind: $0) } }
    }
}
