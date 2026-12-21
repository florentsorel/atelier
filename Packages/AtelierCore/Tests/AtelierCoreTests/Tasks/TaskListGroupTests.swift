@testable import AtelierCore
import Foundation
import Testing

struct TaskListGroupTests {
    private func task(_ name: String, _ state: TaskState, created: Double, entered: Double? = nil) -> AtelierTask {
        AtelierTask(
            name: name,
            projectFolder: URL(filePath: "/p"),
            createdAt: Date(timeIntervalSinceReferenceDate: created),
            state: state,
            stateEnteredAt: entered.map(Date.init(timeIntervalSinceReferenceDate:))
        )
    }

    private func names(_ sections: [TaskListSection]) -> [String] {
        sections.map { "\($0.group): " + $0.tasks.map(\.name).joined(separator: ", ") }
    }

    @Test func groupsInListOrderAndLeavesOutEmptyGroupsAndArchivedTasks() {
        let tasks = [
            task("later", .upcoming, created: 1),
            task("site", .review, created: 2),
            task("old", .done, created: 3),
            task("amm", .running, created: 4),
            task("toto", .waiting, created: 5),
        ]

        #expect(names(TaskListGroup.grouped(tasks)) == [
            "needsYou: toto",
            "running: amm",
            "review: site",
            "upcoming: later",
        ])
    }

    @Test func groupsThatNeedTheUserFollowTheAttentionQueue() {
        let tasks = [
            task("toto", .waiting, created: 1, entered: 10),
            task("docs", .permission, created: 2, entered: 20),
            task("api", .waiting, created: 3, entered: 5),
        ]

        #expect(names(TaskListGroup.grouped(tasks)) == ["needsYou: docs, api, toto"])
    }

    @Test func runningTasksKeepTheirCreationOrder() {
        let tasks = [
            task("infra", .running, created: 2, entered: 1),
            task("amm", .running, created: 1, entered: 9),
        ]

        #expect(names(TaskListGroup.grouped(tasks)) == ["running: amm, infra"])
    }

    @Test func everyStateButDoneHasAGroup() {
        for state in TaskState.allCases {
            #expect((TaskListGroup(state) == nil) == (state == .done))
        }
    }
}
