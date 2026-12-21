import Foundation

/// One line of the attention queue: a task that needs the user, and what it asks of them.
public struct AttentionRow: Sendable, Equatable, Identifiable {
    public enum Reason: Sendable, Equatable {
        /// The request is `nil` when no request of the agent can still be answered, for
        /// example once the user stopped the turn.
        case permission(PermissionRequest?)
        /// The agent's last words, when this run of the app saw them.
        case question(String?)
        case review
        case failure
    }

    public let task: AtelierTask
    public let reason: Reason

    public var id: TaskID { task.id }

    /// Since when the task waits: the queue orders by it.
    public var waitingSince: Date { task.stateEnteredAt }

    public init(task: AtelierTask, reason: Reason) {
        self.task = task
        self.reason = reason
    }
}

extension AttentionQueue {
    /// The queue's tasks as rows, in queue order. A permission row carries the request to
    /// answer and a question row the question, each read from the task's conversation.
    public func rows(
        permission: (TaskID) -> PermissionRequest?,
        question: (TaskID) -> String?
    ) -> [AttentionRow] {
        tasks.compactMap { task in
            let reason: AttentionRow.Reason
            switch task.state {
            case .permission: reason = .permission(permission(task.id))
            case .waiting: reason = .question(question(task.id).flatMap(Self.trimmed))
            case .review: reason = .review
            case .failed: reason = .failure
            case .upcoming, .running, .done: return nil
            }
            return AttentionRow(task: task, reason: reason)
        }
    }

    private static func trimmed(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
