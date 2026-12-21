import Foundation

extension AtelierTask {
    /// Moves the task to `state` and returns the journal entry that tells the change, or
    /// `nil` when the task did not move. Save both with `TaskStore.record(_:entries:)`.
    public mutating func move(to state: TaskState, at date: Date) -> JournalEntry? {
        enter(state, at: date).map { previous in
            JournalEntry(taskID: id, date: date, event: .stateChanged(from: previous, to: state))
        }
    }

    /// Applies the end of a session that nobody stopped. At launch no session runs yet, so a
    /// task saved as running or asking a permission lost its agent while it worked: the app
    /// crashed or was killed before it could stop the session. Such an end fails the task, as
    /// any unrequested end of a working session does. A quit through the app stops its
    /// sessions first, so their tasks are already saved in another state.
    public mutating func settleLostSession(at date: Date) -> JournalEntry? {
        var machine = TaskStateMachine(state: state)
        machine.apply(.session(.exited(status: 0)))
        return move(to: machine.state, at: date)
    }
}
