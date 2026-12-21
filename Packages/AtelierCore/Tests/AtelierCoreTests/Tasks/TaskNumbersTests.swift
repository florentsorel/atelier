import AtelierCore
import Foundation
import Testing

struct TaskNumbersTests {
    private func task(_ name: String, _ state: TaskState, created: Double) -> AtelierTask {
        AtelierTask(
            name: name,
            projectFolder: URL(filePath: "/p"),
            createdAt: Date(timeIntervalSinceReferenceDate: created),
            state: state
        )
    }

    @Test func numbersFollowTheCreationOrder() {
        let numbers = TaskNumbers([
            task("toto", .waiting, created: 5),
            task("later", .upcoming, created: 1),
            task("docs", .permission, created: 6),
            task("site", .review, created: 2),
        ])

        #expect(numbers.tasks.map(\.name) == ["later", "site", "toto", "docs"])
        #expect(numbers.task(number: 1)?.name == "later")
        #expect(numbers.task(number: 4)?.name == "docs")
    }

    @Test func aTaskKeepsItsNumberWhenItsStateChanges() {
        var amm = task("amm", .running, created: 1)
        let toto = task("toto", .running, created: 2)
        let before = TaskNumbers([amm, toto])

        amm.enter(.permission, at: Date(timeIntervalSinceReferenceDate: 3))
        let after = TaskNumbers([amm, toto])

        #expect(before.number(of: toto.id) == 2)
        #expect(after.number(of: toto.id) == 2)
        #expect(after.number(of: amm.id) == 1)
    }

    @Test func tasksCreatedAtTheSameMomentKeepOneOrder() {
        let first = task("a", .running, created: 1)
        let second = task("b", .waiting, created: 1)

        #expect(TaskNumbers([first, second]).tasks.map(\.id) == TaskNumbers([second, first]).tasks.map(\.id))
    }

    @Test func numbersOutsideOneToNineOrPastTheListReachNoTask() {
        let tasks = (0..<12).map { task("t\($0)", .upcoming, created: Double($0)) }
        let numbers = TaskNumbers(tasks)

        #expect(numbers.task(number: 0) == nil)
        #expect(numbers.task(number: 9)?.name == "t8")
        #expect(numbers.task(number: 10) == nil)
        #expect(TaskNumbers(Array(tasks.prefix(2))).task(number: 3) == nil)
        #expect(TaskNumbers([]).task(number: 1) == nil)
    }

    @Test func aTaskKnowsItsNumberOnlyWithinTheFirstNine() {
        let tasks = (0..<10).map { task("t\($0)", .upcoming, created: Double($0)) }
        let numbers = TaskNumbers(tasks)

        #expect(numbers.number(of: tasks[0].id) == 1)
        #expect(numbers.number(of: tasks[8].id) == 9)
        #expect(numbers.number(of: tasks[9].id) == nil)
        #expect(numbers.number(of: TaskID()) == nil)
    }

    @Test func archivedTasksTakeNoNumber() {
        let archived = task("old", .done, created: 0)
        let numbers = TaskNumbers([archived, task("amm", .running, created: 1)])

        #expect(numbers.number(of: archived.id) == nil)
        #expect(numbers.task(number: 1)?.name == "amm")
    }
}
