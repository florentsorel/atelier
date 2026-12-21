import AtelierCore
import Foundation

extension TaskListGroup {
    var title: LocalizedStringResource {
        switch self {
        case .needsYou:
            LocalizedStringResource("sidebar.group.needsYou", defaultValue: "Waiting for You", comment: "Task list section: tasks whose agent asks a permission or a question. Plural in French.")
        case .running: AgentState.running.title
        case .review: AgentState.review.title
        case .failed: AgentState.error.title
        case .upcoming: AgentState.upcoming.title
        }
    }
}
