import Foundation

/// One event of a task's journal. A journal only grows: entries are never changed or removed.
public struct JournalEntry: Sendable, Equatable {
    public var taskID: TaskID
    public var date: Date
    public var event: JournalEvent

    public init(taskID: TaskID, date: Date = .now, event: JournalEvent) {
        self.taskID = taskID
        self.date = date
        self.event = event
    }
}
