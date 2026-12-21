@testable import AtelierCore
import Foundation
import Testing

struct TaskStateMachineTests {
    private let started = TaskEvent.session(.received(.sessionStarted(SessionInfo(sessionID: "s-1"))))
    private let toolUse = TaskEvent.session(.received(.assistant([
        .toolUse(ToolUse(id: "t-1", name: "Bash", input: .object(["command": "ls"]))),
    ])))
    private let toolResult = TaskEvent.session(.received(.toolResults([
        ToolResult(toolUseID: "t-1", text: "a.txt", isError: false),
    ])))
    private let blocked = TaskEvent.session(.received(.turnSummary(
        TurnSummary(category: .blocked, detail: "Asked about the color.", needsAction: "Red or blue?")
    )))
    private let reviewReady = TaskEvent.session(.received(.turnSummary(
        TurnSummary(category: .reviewReady, detail: "Renamed the file.", needsAction: "")
    )))
    private let success = TaskEvent.session(.received(.turnEnded(TurnResult(outcome: .success, text: "Done."))))

    private func permission(_ id: String) -> TaskEvent {
        .session(.received(.permissionRequest(
            PermissionRequest(id: id, toolName: "Bash", input: .object(["command": .string("rm \(id)")]))
        )))
    }

    private func state(after events: [TaskEvent], from initial: TaskState = .upcoming) -> TaskState {
        var machine = TaskStateMachine(state: initial)
        for event in events {
            machine.apply(event)
        }
        return machine.state
    }

    @Test func launchingKeepsTheTaskUpcoming() {
        #expect(state(after: [.session(.launched), started]) == .upcoming)
    }

    @Test func turnStartMakesItRunning() {
        #expect(state(after: [.session(.launched), .session(.sentMessage)]) == .running)
    }

    @Test func toolCallMakesItRunning() {
        #expect(state(after: [.session(.launched), toolUse]) == .running)
        #expect(state(after: [.session(.launched), .session(.sentMessage), toolUse, toolResult]) == .running)
    }

    @Test func permissionRequestAsksForPermission() {
        #expect(state(after: [.session(.launched), .session(.sentMessage), permission("p-1")]) == .permission)
    }

    @Test func staysInPermissionUntilEveryRequestIsAnswered() {
        let events: [TaskEvent] = [.session(.launched), .session(.sentMessage), permission("p-1"), permission("p-2")]

        #expect(state(after: events + [.session(.answeredPermission(requestID: "p-1"))]) == .permission)
        #expect(state(after: events + [
            .session(.answeredPermission(requestID: "p-1")),
            .session(.answeredPermission(requestID: "p-2")),
        ]) == .running)
    }

    @Test func blockedSummaryWaitsForTheUser() {
        #expect(state(after: [.session(.launched), .session(.sentMessage), blocked, success]) == .waiting)
    }

    @Test func reviewReadySummaryAsksForAReview() {
        #expect(state(after: [.session(.launched), .session(.sentMessage), reviewReady, success]) == .review)
    }

    @Test func successWithoutSummaryAsksForAReview() {
        #expect(state(after: [.session(.launched), .session(.sentMessage), success]) == .review)
    }

    @Test func answeringAQuestionRunsAgain() {
        #expect(state(after: [.session(.launched), .session(.sentMessage), blocked, .session(.sentMessage)]) == .running)
    }

    @Test(arguments: [TaskEvent.archived, .pullRequestMerged])
    func archivingOrMergingMakesItDone(event: TaskEvent) {
        #expect(state(after: [event]) == .done)
        #expect(state(after: [.session(.launched), .session(.sentMessage), event]) == .done)
    }

    @Test func doneIgnoresLaterSessionEvents() {
        #expect(state(after: [.archived, .session(.sentMessage), permission("p-1")]) == .done)
    }

    @Test func sessionExitingWithAnErrorFails() {
        #expect(state(after: [.session(.launched), .session(.sentMessage), .session(.exited(status: 1))]) == .failed)
    }

    @Test func turnEndingOnAnErrorFails() {
        let error = TaskEvent.session(.received(.turnEnded(TurnResult(outcome: .error(subtype: "error_max_turns")))))

        #expect(state(after: [.session(.launched), .session(.sentMessage), error]) == .failed)
    }

    private let interrupted = TaskEvent.session(.received(.turnEnded(TurnResult(outcome: .error(subtype: "error_during_execution")))))

    @Test func interruptingATurnAsksForAReview() {
        #expect(state(after: [
            .session(.launched), .session(.sentMessage), .session(.requestedInterrupt), interrupted,
        ]) == .review)
    }

    @Test func interruptingThenStoppingKeepsTheReview() {
        #expect(state(after: [
            .session(.launched), .session(.sentMessage), .session(.requestedInterrupt), interrupted,
            .session(.requestedStop), .session(.exited(status: SIGTERM)),
        ]) == .review)
    }

    @Test func stoppingAWorkingSessionAsksForAReview() {
        #expect(state(after: [
            .session(.launched), .session(.sentMessage), permission("p-1"),
            .session(.requestedStop), .session(.exited(status: SIGTERM)),
        ]) == .review)
    }

    @Test func cleanExitInTheMiddleOfATurnFails() {
        #expect(state(after: [.session(.launched), .session(.sentMessage), .session(.exited(status: 0))]) == .failed)
        #expect(state(after: [
            .session(.launched), .session(.sentMessage), permission("p-1"), .session(.exited(status: 0)),
        ]) == .failed)
    }

    @Test func exitingAfterAFinishedTurnKeepsTheReview() {
        #expect(state(after: [.session(.launched), .session(.sentMessage), success, .session(.exited(status: 0))]) == .review)
    }

    @Test func aNewSessionStartsFromTheTaskState() {
        #expect(state(after: [.session(.launched)], from: .failed) == .failed)
        #expect(state(after: [.session(.launched), .session(.sentMessage)], from: .failed) == .running)
    }

    @Test(arguments: [
        (SessionStatus.starting, false, TaskState.review, TaskState.review),
        (.ready, false, .upcoming, .upcoming),
        (.working, false, .waiting, .running),
        (.needsPermission, false, .running, .permission),
        (.waitingForAnswer(question: "Red or blue?"), false, .running, .waiting),
        (.readyForReview(summary: "Done."), false, .running, .review),
        (.turnFailed(reason: "error_max_turns"), false, .running, .failed),
        (.failed(exitStatus: 1), false, .running, .failed),
        (.interrupted, false, .running, .review),
        (.ended, true, .running, .review),
        (.ended, true, .permission, .review),
        (.ended, false, .running, .failed),
        (.ended, false, .permission, .failed),
        (.ended, false, .upcoming, .upcoming),
        (.ended, false, .waiting, .waiting),
        (.ended, true, .waiting, .waiting),
        (.ended, false, .review, .review),
        (.ended, false, .failed, .failed),
    ])
    func derivesTheTaskStateFromTheSessionStatus(
        status: SessionStatus,
        stopRequested: Bool,
        current: TaskState,
        expected: TaskState
    ) {
        #expect(TaskStateMachine.state(after: status, stopRequested: stopRequested, from: current) == expected)
    }
}
