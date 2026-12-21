import AtelierCore
import Foundation
import Testing

struct AttentionQueueTests {
    private let origin = Date(timeIntervalSinceReferenceDate: 10_000)

    private func task(
        _ name: String,
        _ state: TaskState,
        enteredAfter seconds: TimeInterval,
        id: String? = nil,
        archived: Bool = false
    ) -> AtelierTask {
        AtelierTask(
            id: id.flatMap(UUID.init(uuidString:)).map(TaskID.init) ?? TaskID(),
            name: name,
            projectFolder: URL(filePath: "/tmp/\(name)", directoryHint: .isDirectory),
            createdAt: origin,
            isArchived: archived,
            state: state,
            stateEnteredAt: origin.addingTimeInterval(seconds)
        )
    }

    private func names(_ tasks: [AtelierTask]) -> [String] {
        AttentionQueue(from: tasks).tasks.map(\.name)
    }

    @Test func permissionsThenQuestionsThenReviewsThenFailures() {
        let tasks = [
            task("failed", .failed, enteredAfter: 0),
            task("review", .review, enteredAfter: 1),
            task("waiting", .waiting, enteredAfter: 2),
            task("permission", .permission, enteredAfter: 3),
        ]

        #expect(names(tasks) == ["permission", "waiting", "review", "failed"])
    }

    @Test func oldestFirstWithinAState() {
        let tasks = [
            task("new", .waiting, enteredAfter: 30),
            task("old", .waiting, enteredAfter: 10),
            task("middle", .waiting, enteredAfter: 20),
            task("recent permission", .permission, enteredAfter: 40),
        ]

        #expect(names(tasks) == ["recent permission", "old", "middle", "new"])
    }

    @Test func tiesBreakOnTheTaskID() {
        let first = task("first", .review, enteredAfter: 5, id: "00000000-0000-0000-0000-000000000001")
        let second = task("second", .review, enteredAfter: 5, id: "00000000-0000-0000-0000-000000000002")

        #expect(names([second, first]) == ["first", "second"])
        #expect(names([first, second]) == ["first", "second"])
    }

    @Test func leavesOutTasksThatDoNotNeedTheUser() {
        let tasks = [
            task("upcoming", .upcoming, enteredAfter: 0),
            task("running", .running, enteredAfter: 0),
            task("done", .done, enteredAfter: 0),
            task("archived review", .review, enteredAfter: 0, archived: true),
            task("review", .review, enteredAfter: 0),
        ]

        #expect(names(tasks) == ["review"])
    }

    @Test func nextIsTheHeadOfTheQueue() {
        #expect(AttentionQueue(from: []).next == nil)
        #expect(AttentionQueue(from: [
            task("review", .review, enteredAfter: 0),
            task("permission", .permission, enteredAfter: 9),
        ]).next?.name == "permission")
    }
}
