/// The states the user sees for a task, as named in the design system.
public enum AgentState: Sendable, CaseIterable {
    case upcoming
    case running
    case permission
    case waiting
    case review
    case done
    case error
}
