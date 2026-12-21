/// The numbers of the shortcuts that go to a task (⌃⌥1 to ⌃⌥9). A task keeps its number while
/// its state changes: the sidebar regroups tasks at every turn of an agent, and a number that
/// followed it would send the same keys to another task a moment later.
public struct TaskNumbers: Sendable, Equatable {
    /// The numbered tasks first, in creation order.
    public let tasks: [AtelierTask]

    /// The numbers a shortcut can reach: one key per digit.
    public static let numbers = 1...9

    /// Archived tasks are left out, as in the sidebar.
    public init(_ tasks: [AtelierTask]) {
        self.tasks = tasks
            .filter { $0.isArchived == false }
            .sorted { ($0.createdAt, $0.id.description) < ($1.createdAt, $1.id.description) }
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
