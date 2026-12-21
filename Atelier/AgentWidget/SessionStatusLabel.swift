import AtelierCore
import SwiftUI

/// The session's state, or a quiet word when it asks nothing and is not working.
struct SessionStatusLabel: View {
    let status: SessionStatus

    var body: some View {
        if let state = status.agentState {
            AgentStateBadge(state: state)
        } else {
            StateCapsule(
                title: Text(quietTitle),
                symbolName: "circle",
                symbolColor: .secondary,
                textColor: .secondary,
                background: nil
            )
        }
    }

    private var quietTitle: LocalizedStringResource {
        switch status {
        case .interrupted: LocalizedStringResource("Stopped", comment: "Session state after the user interrupts the agent.")
        case .ended: LocalizedStringResource("Ended", comment: "Session state after the Claude Code process exits.")
        default: LocalizedStringResource("Ready", comment: "Session state before the first message.")
        }
    }
}
