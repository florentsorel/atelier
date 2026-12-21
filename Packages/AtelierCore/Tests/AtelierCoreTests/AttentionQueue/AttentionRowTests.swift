import AtelierCore
import Foundation
import Testing

struct AttentionRowTests {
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

    private let request = PermissionRequest(id: "r1", toolName: "Bash", input: .object(["command": .string("git push")]))

    @Test func rowsFollowTheQueueAndSayWhyEachTaskWaits() {
        let tasks = [
            task("failed", .failed),
            task("review", .review),
            task("running", .running),
            task("waiting", .waiting),
            task("permission", .permission),
        ]
        let byName = Dictionary(uniqueKeysWithValues: tasks.map { ($0.id, $0.name) })

        let rows = AttentionQueue(from: tasks).rows(
            permission: { byName[$0] == "permission" ? request : nil },
            question: { byName[$0] == "waiting" ? "Keep the old route?" : nil }
        )

        #expect(rows.map(\.task.name) == ["permission", "waiting", "review", "failed"])
        #expect(rows.map(\.reason) == [
            .permission(request),
            .question("Keep the old route?"),
            .review,
            .failure,
        ])
    }

    @Test func onlyAPermissionRowAsksForTheRequestAndOnlyAQuestionRowForTheQuestion() {
        var askedForPermission: [String] = []
        var askedForQuestion: [String] = []
        let tasks = [task("permission", .permission), task("waiting", .waiting), task("review", .review)]
        let names = Dictionary(uniqueKeysWithValues: tasks.map { ($0.id, $0.name) })

        _ = AttentionQueue(from: tasks).rows(
            permission: { id in
                askedForPermission.append(names[id] ?? "")
                return nil
            },
            question: { id in
                askedForQuestion.append(names[id] ?? "")
                return nil
            }
        )

        #expect(askedForPermission == ["permission"])
        #expect(askedForQuestion == ["waiting"])
    }

    @Test func aPermissionWithNoAnswerableRequestStaysInTheQueue() {
        let rows = AttentionQueue(from: [task("permission", .permission)]).rows(permission: { _ in nil }, question: { _ in nil })

        #expect(rows.map(\.reason) == [.permission(nil)])
    }

    @Test func aBlankQuestionIsNoQuestionAndATrimmedOneLosesItsMargins() {
        let blank = task("blank", .waiting, enteredAfter: 0)
        let padded = task("padded", .waiting, enteredAfter: 1)

        let rows = AttentionQueue(from: [blank, padded]).rows(
            permission: { _ in nil },
            question: { $0 == blank.id ? " \n " : "\nWhich one?\n" }
        )

        #expect(rows.map(\.reason) == [.question(nil), .question("Which one?")])
    }

    @Test func aRowWaitsSinceItsTaskEnteredItsState() {
        let review = task("review", .review, enteredAfter: 42)

        let row = AttentionQueue(from: [review]).rows(permission: { _ in nil }, question: { _ in nil }).first

        #expect(row?.id == review.id)
        #expect(row?.waitingSince == origin.addingTimeInterval(42))
    }
}
