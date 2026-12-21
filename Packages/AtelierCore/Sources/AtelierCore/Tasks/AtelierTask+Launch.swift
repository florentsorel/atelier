import Foundation

extension AtelierTask {
    /// Whether an agent may be started for the task. An archived task never runs again.
    public var isLaunchable: Bool { isArchived == false }

    /// The task as it stands now, with the worktree that a launch prepared from an earlier
    /// copy of it. The launch waited on Git meanwhile, and the task may have changed: its
    /// state and sessions are kept, only the worktree comes from the launch, and with it the
    /// agent widget. Nil when the task was archived meanwhile, which ends the launch.
    public func adoptingWorktree(of prepared: AtelierTask) -> AtelierTask? {
        guard isLaunchable, prepared.id == id else { return nil }
        var task = self
        task.worktree = prepared.worktree
        task.settleWidgets()
        return task
    }
}
