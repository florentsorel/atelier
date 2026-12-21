import AtelierCore
import Foundation
import Testing

struct AttentionQueueTests {
    private let origin = Date(timeIntervalSinceReferenceDate: 10_000)

    private func task(
        _ name: String,
        _ state: TaskState,
        enteredAfter seconds: TimeInterval
    ) -> AtelierTask {
        AtelierTask(
            name: name,
            projectFolder: URL(filePath: "/tmp/\(name)", directoryHint: .isDirectory),
            createdAt: origin,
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

    @Test func tiesKeepTheInputOrder() {
        let first = task("first", .review, enteredAfter: 5)
        let second = task("second", .review, enteredAfter: 5)
        let third = task("third", .review, enteredAfter: 5)

        #expect(names([first, second, third]) == ["first", "second", "third"])
        #expect(names([third, first, second]) == ["third", "first", "second"])
    }

    @Test func leavesOutTasksThatDoNotNeedTheUser() {
        let tasks = [
            task("upcoming", .upcoming, enteredAfter: 0),
            task("running", .running, enteredAfter: 0),
            task("done", .done, enteredAfter: 0),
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
