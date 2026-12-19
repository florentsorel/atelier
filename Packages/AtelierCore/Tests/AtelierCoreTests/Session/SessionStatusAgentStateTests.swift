@testable import AtelierCore
import Testing

struct SessionStatusAgentStateTests {
    @Test(arguments: [
        (SessionStatus.starting, AgentState?.some(.running)),
        (.working, .running),
        (.needsPermission, .permission),
        (.waitingForAnswer(question: "Red or blue?"), .waiting),
        (.readyForReview(summary: "Done."), .review),
        (.turnFailed(reason: "error_max_turns"), .error),
        (.failed(exitStatus: 1), .error),
        (.ready, nil),
        (.interrupted, nil),
        (.ended, nil),
    ])
    func mapsEachStatusToTheStateShown(status: SessionStatus, expected: AgentState?) {
        #expect(status.agentState == expected)
    }
}
