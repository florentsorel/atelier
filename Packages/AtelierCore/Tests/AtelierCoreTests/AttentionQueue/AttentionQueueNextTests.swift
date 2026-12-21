import AtelierCore
import Foundation
import Testing

struct AttentionQueueNextTests {
    private let origin = Date(timeIntervalSinceReferenceDate: 10_000)

    private func task(_ name: String, _ state: TaskState, enteredAfter seconds: TimeInterval = 0) -> AtelierTask {
        AtelierTask(
            name: name,
            projectFolder: URL(filePath: "/tmp/\(name)", directoryHint: .isDirectory),
            createdAt: origin,
            state: state,
            stateEnteredAt: origin.addingTimeInterval(seconds)
        )
    }

    @Test func withoutACurrentTaskItIsTheHead() {
        let permission = task("permission", .permission)
        let queue = AttentionQueue(from: [task("review", .review), permission])

        #expect(queue.next(after: nil)?.id == permission.id)
    }

    @Test func aCurrentTaskOutsideTheQueueLeadsToTheHead() {
        let running = task("running", .running)
        let waiting = task("waiting", .waiting)
        let queue = AttentionQueue(from: [running, task("review", .review), waiting])

        #expect(queue.next(after: running.id)?.id == waiting.id)
        #expect(queue.next(after: TaskID())?.id == waiting.id)
    }

    @Test func goesToTheFollowingTaskAndWrapsAround() {
        let permission = task("permission", .permission)
        let waiting = task("waiting", .waiting)
        let failed = task("failed", .failed)
        let queue = AttentionQueue(from: [failed, waiting, permission])

        #expect(queue.next(after: permission.id)?.id == waiting.id)
        #expect(queue.next(after: waiting.id)?.id == failed.id)
        #expect(queue.next(after: failed.id)?.id == permission.id)
    }

    @Test func aLoneTaskLeadsToItself() {
        let review = task("review", .review)

        #expect(AttentionQueue(from: [review]).next(after: review.id)?.id == review.id)
    }

    @Test func anEmptyQueueHasNoNextTask() {
        let running = task("running", .running)

        #expect(AttentionQueue(from: [running]).next(after: running.id) == nil)
        #expect(AttentionQueue(from: []).next(after: nil) == nil)
    }
}
