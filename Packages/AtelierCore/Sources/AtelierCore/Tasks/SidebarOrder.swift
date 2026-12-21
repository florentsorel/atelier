/// The tasks in the order the sidebar lists them, numbered from 1 for the shortcuts that go
/// to a task (⌥1 to ⌥9).
public struct SidebarOrder: Sendable, Equatable {
    public let tasks: [AtelierTask]

    /// The numbers a shortcut can reach: one key per digit.
    public static let numbers = 1...9

    /// Archived tasks are left out, as in the sidebar.
    public init(_ tasks: [AtelierTask]) {
        self.tasks = TaskListGroup.grouped(tasks).flatMap(\.tasks)
    }

    public func task(number: Int) -> AtelierTask? {
        guard Self.numbers.contains(number), number <= tasks.count else { return nil }
        return tasks[number - 1]
    }

    public func number(of id: TaskID) -> Int? {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return nil }
        let number = index + 1
        return Self.numbers.contains(number) ? number : nil
    }
}
