/// Something that changes a task's state.
public enum TaskEvent: Sendable, Equatable {
    case session(SessionEvent)
    case archived
    case pullRequestMerged
}
