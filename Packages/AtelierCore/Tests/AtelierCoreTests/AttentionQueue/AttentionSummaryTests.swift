import AtelierCore
import Foundation
import Testing

struct AttentionSummaryTests {
    private func task(_ name: String, _ state: TaskState, created: TimeInterval, entered: TimeInterval = 0) -> AtelierTask {
        AtelierTask(
            name: name,
            projectFolder: URL(filePath: "/tmp/\(name)", directoryHint: .isDirectory),
            createdAt: Date(timeIntervalSinceReferenceDate: created),
            state: state,
            stateEnteredAt: Date(timeIntervalSinceReferenceDate: entered)
        )
    }

    @Test func countsTheQueueAndListsWorkingTasksOldestFirst() {
        let summary = AttentionSummary(tasks: [
            task("infra", .running, created: 20),
            task("site", .review, created: 1),
            task("amm", .running, created: 10),
            task("done", .done, created: 0),
            task("later", .upcoming, created: 0),
            task("toto", .waiting, created: 2),
        ])

        #expect(summary.waitingCount == 2)
        #expect(summary.working.map(\.name) == ["amm", "infra"])
    }

    @Test func theMostUrgentStateIsTheHeadOfTheQueue() {
        #expect(AttentionSummary(tasks: []).mostUrgentState == nil)
        #expect(AttentionSummary(tasks: [task("amm", .running, created: 0)]).mostUrgentState == nil)
        #expect(AttentionSummary(tasks: [
            task("failed", .failed, created: 0),
            task("toto", .waiting, created: 0, entered: 50),
            task("site", .review, created: 0),
        ]).mostUrgentState == .waiting)
    }
}
