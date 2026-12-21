@testable import AtelierCore
import Foundation
import Testing

struct AtelierTaskJournalTests {
    private let created = Date(timeIntervalSinceReferenceDate: 1_000)
    private let later = Date(timeIntervalSinceReferenceDate: 2_000)

    private func task(in state: TaskState) -> AtelierTask {
        AtelierTask(name: "toto", projectFolder: URL(filePath: "/p"), createdAt: created, state: state)
    }

    @Test func moveTellsTheChange() {
        var task = task(in: .upcoming)

        let entry = task.move(to: .running, at: later)

        #expect(entry == JournalEntry(taskID: task.id, date: later, event: .stateChanged(from: .upcoming, to: .running)))
        #expect(task.state == .running)
        #expect(task.stateEnteredAt == later)
    }

    @Test func stayingInAStateTellsNothing() {
        var task = task(in: .waiting)

        #expect(task.move(to: .waiting, at: later) == nil)
        #expect(task.stateEnteredAt == created)
    }

    @Test(arguments: [TaskState.running, .permission])
    func aLostWorkingSessionFailsTheTask(state: TaskState) {
        var task = task(in: state)

        let entry = task.settleLostSession(at: later)

        #expect(task.state == .failed)
        #expect(entry?.event == .stateChanged(from: state, to: .failed))
    }

    @Test(arguments: [TaskState.upcoming, .waiting, .review, .failed, .done])
    func aLostSessionKeepsAStateThatAsksNothingOfTheAgent(state: TaskState) {
        var task = task(in: state)

        #expect(task.settleLostSession(at: later) == nil)
        #expect(task.state == state)
    }
}
