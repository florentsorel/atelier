import AtelierCore
import SwiftUI

extension AgentState {
    var title: LocalizedStringResource {
        switch self {
        case .upcoming: LocalizedStringResource("Upcoming", comment: "Agent state: a task noted for later, not started.")
        case .running: LocalizedStringResource("Running", comment: "Agent state: the agent is working.")
        case .permission: LocalizedStringResource("Permission", comment: "Agent state: the agent asks permission to use a tool.")
        case .waiting: LocalizedStringResource("Waiting for You", comment: "Agent state: the agent asked the user a question.")
        case .review: LocalizedStringResource("To Review", comment: "Agent state: the agent finished and its changes wait for review.")
        case .done: LocalizedStringResource("Done", comment: "Agent state: the task is finished.")
        case .error: LocalizedStringResource("Error", comment: "Agent state: the session stopped without finishing.")
        }
    }

    /// The shape of the state, so that it never relies on color alone.
    var symbolName: String {
        switch self {
        case .upcoming: "circle.dotted"
        case .running: "progress.indicator"
        case .permission: "exclamationmark.triangle.fill"
        case .waiting: "circle.fill"
        case .review: "square"
        case .done: "checkmark"
        case .error: "xmark"
        }
    }

    var color: Color {
        switch self {
        case .upcoming: Color(.stateIdle)
        case .running: Color(.stateRun)
        case .permission, .waiting: Color(.stateWait)
        case .review, .done: Color(.stateReview)
        case .error: Color(.stateError)
        }
    }

    /// The badge fill. States that ask nothing of the user have none.
    var badgeBackground: Color? {
        switch self {
        case .upcoming, .done: nil
        case .running: Color(.stateRunBackground)
        case .permission, .waiting: Color(.stateWaitBackground)
        case .review: Color(.stateReviewBackground)
        case .error: Color(.stateErrorBackground)
        }
    }

    var textColor: Color {
        switch self {
        case .upcoming, .done: .secondary
        case .running: Color(.stateRunText)
        case .permission, .waiting: Color(.stateWaitText)
        case .review: Color(.stateReviewText)
        case .error: Color(.stateErrorText)
        }
    }
}
