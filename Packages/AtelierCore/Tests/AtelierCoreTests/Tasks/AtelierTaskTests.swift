import AtelierCore
import Foundation
import Testing

struct AtelierTaskTests {
    private let created = Date(timeIntervalSinceReferenceDate: 1_000)

    private func task() -> AtelierTask {
        AtelierTask(name: "toto", projectFolder: URL(filePath: "/tmp/toto", directoryHint: .isDirectory), createdAt: created)
    }

    @Test func startsUpcomingSinceItsCreation() {
        let task = task()

        #expect(task.state == .upcoming)
        #expect(task.stateEnteredAt == created)
        #expect(task.widgets.widgets.isEmpty)
    }

    @Test func enteringAStateRecordsWhenAndReturnsThePreviousOne() {
        var task = task()
        let later = created.addingTimeInterval(60)

        let previous = task.enter(.running, at: later)

        #expect(previous == .upcoming)
        #expect(task.state == .running)
        #expect(task.stateEnteredAt == later)
    }

    @Test func stayingInAStateKeepsItsDate() {
        var task = task()
        task.enter(.waiting, at: created.addingTimeInterval(60))

        let previous = task.enter(.waiting, at: created.addingTimeInterval(120))

        #expect(previous == nil)
        #expect(task.stateEnteredAt == created.addingTimeInterval(60))
    }

    @Test func doneIsFinal() {
        var task = task()
        task.archive(at: created.addingTimeInterval(60))

        let previous = task.enter(.running, at: created.addingTimeInterval(120))

        #expect(previous == nil)
        #expect(task.state == .done)
        #expect(task.stateEnteredAt == created.addingTimeInterval(60))
    }

    @Test func archivedMeansDone() {
        var task = task()
        #expect(task.isArchived == false)

        let previous = task.archive(at: created.addingTimeInterval(60))

        #expect(previous == .upcoming)
        #expect(task.isArchived)
        #expect(task.state == .done)
    }
}
