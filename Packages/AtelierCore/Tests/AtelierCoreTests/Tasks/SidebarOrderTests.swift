import AtelierCore
import Foundation
import Testing

struct SidebarOrderTests {
    private func task(_ name: String, _ state: TaskState, created: Double, entered: Double? = nil) -> AtelierTask {
        AtelierTask(
            name: name,
            projectFolder: URL(filePath: "/p"),
            createdAt: Date(timeIntervalSinceReferenceDate: created),
            state: state,
            stateEnteredAt: entered.map(Date.init(timeIntervalSinceReferenceDate:))
        )
    }

    @Test func numbersFollowTheSidebarGroups() {
        let order = SidebarOrder([
            task("later", .upcoming, created: 1),
            task("site", .review, created: 2),
            task("old", .done, created: 3),
            task("amm", .running, created: 4),
            task("toto", .waiting, created: 5),
            task("docs", .permission, created: 6),
            task("broken", .failed, created: 7),
        ])

        #expect(order.tasks.map(\.name) == ["docs", "toto", "amm", "site", "broken", "later"])
        #expect(order.task(number: 1)?.name == "docs")
        #expect(order.task(number: 3)?.name == "amm")
        #expect(order.task(number: 6)?.name == "later")
    }

    @Test func numbersOutsideOneToNineOrPastTheListReachNoTask() {
        let tasks = (0..<12).map { task("t\($0)", .upcoming, created: Double($0)) }
        let order = SidebarOrder(tasks)

        #expect(order.task(number: 0) == nil)
        #expect(order.task(number: 9)?.name == "t8")
        #expect(order.task(number: 10) == nil)
        #expect(SidebarOrder(Array(tasks.prefix(2))).task(number: 3) == nil)
        #expect(SidebarOrder([]).task(number: 1) == nil)
    }

    @Test func aTaskKnowsItsNumberOnlyWithinTheFirstNine() {
        let tasks = (0..<10).map { task("t\($0)", .upcoming, created: Double($0)) }
        let order = SidebarOrder(tasks)

        #expect(order.number(of: tasks[0].id) == 1)
        #expect(order.number(of: tasks[8].id) == 9)
        #expect(order.number(of: tasks[9].id) == nil)
        #expect(order.number(of: TaskID()) == nil)
    }

    @Test func archivedTasksTakeNoNumber() {
        let archived = task("old", .done, created: 0)
        let order = SidebarOrder([archived, task("amm", .running, created: 1)])

        #expect(order.number(of: archived.id) == nil)
        #expect(order.task(number: 1)?.name == "amm")
    }
}
