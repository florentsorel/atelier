import AtelierCore
import Testing

struct TaskStateAgentStateTests {
    @Test(arguments: [
        (AgentState.upcoming, TaskState.upcoming),
        (.running, .running),
        (.permission, .permission),
        (.waiting, .waiting),
        (.review, .review),
        (.done, .done),
        (.error, .failed),
    ])
    func mapsEachAgentStateToATaskStateAndBack(agentState: AgentState, taskState: TaskState) {
        #expect(TaskState(agentState) == taskState)
        #expect(AgentState(taskState) == agentState)
    }

    @Test func rawValuesAreStable() {
        #expect(TaskState.allCases.map(\.rawValue) == [
            "upcoming", "running", "permission", "waiting", "review", "done", "failed",
        ])
    }
}
