@testable import AtelierCore
import Foundation
import Testing

struct SessionStateTests {
    private let started = SessionEvent.received(.sessionStarted(SessionInfo(sessionID: "s-1")))
    private let toolUse = SessionEvent.received(.assistant([
        .toolUse(ToolUse(id: "t-1", name: "Bash", input: .object(["command": "ls"]))),
    ]))
    private let success = SessionEvent.received(.turnEnded(TurnResult(outcome: .success, text: "Done.")))

    private func permission(_ id: String) -> PermissionRequest {
        PermissionRequest(id: id, toolName: "Bash", input: .object(["command": .string("rm \(id)")]))
    }

    private func state(after events: [SessionEvent]) -> SessionState {
        var state = SessionState()
        for event in events {
            state.apply(event)
        }
        return state
    }

    @Test func startsInStarting() {
        #expect(SessionState().status == .starting)
    }

    @Test func launchMakesItReady() {
        let state = state(after: [.launched])

        #expect(state.status == .ready)
        #expect(state.sessionID == nil)
    }

    @Test func stoppedSessionEndsWhateverItsExitStatus() {
        let state = state(after: [.launched, .sentMessage, .requestedStop, .exited(status: SIGTERM)])

        #expect(state.status == .ended)
    }

    @Test func sessionStartMakesItReadyAndKeepsTheID() {
        let state = state(after: [started])

        #expect(state.status == .ready)
        #expect(state.sessionID == "s-1")
    }

    @Test func sessionStartAtANewTurnDoesNotResetTheStatus() {
        let state = state(after: [started, .sentMessage, started])

        #expect(state.status == .working)
    }

    @Test func sendingAMessageStartsWork() {
        let state = state(after: [started, .sentMessage])

        #expect(state.status == .working)
    }

    @Test func permissionRequestNeedsTheUser() {
        let request = permission("a")

        let state = state(after: [started, .sentMessage, toolUse, .received(.permissionRequest(request))])

        #expect(state.status == .needsPermission)
        #expect(state.pendingPermissions == [request])
    }

    @Test func answeringTheLastPermissionResumesWork() {
        let state = state(after: [
            started, .sentMessage,
            .received(.permissionRequest(permission("a"))),
            .answeredPermission(requestID: "a"),
        ])

        #expect(state.status == .working)
        #expect(state.pendingPermissions.isEmpty)
    }

    @Test func staysBlockedWhileAnotherPermissionIsPending() {
        let state = state(after: [
            started, .sentMessage,
            .received(.permissionRequest(permission("a"))),
            .received(.permissionRequest(permission("b"))),
            .answeredPermission(requestID: "a"),
            toolUse,
        ])

        #expect(state.status == .needsPermission)
        #expect(state.pendingPermissions.map(\.id) == ["b"])
    }

    @Test func blockedSummaryWaitsForAnAnswerEvenAfterTheResult() {
        let summary = TurnSummary(category: .blocked, detail: "Red or blue?", needsAction: "Pick red or blue.")

        let state = state(after: [started, .sentMessage, .received(.turnSummary(summary)), success])

        #expect(state.status == .waitingForAnswer(question: "Pick red or blue."))
    }

    @Test func blockedSummaryWithoutActionFallsBackToTheDetail() {
        let summary = TurnSummary(category: .blocked, detail: "Red or blue?", needsAction: "")

        let state = state(after: [started, .sentMessage, .received(.turnSummary(summary))])

        #expect(state.status == .waitingForAnswer(question: "Red or blue?"))
    }

    @Test(arguments: [TurnSummary.Category.reviewReady, .other("something_new")])
    func otherSummariesAreReadyForReview(category: TurnSummary.Category) {
        let summary = TurnSummary(category: category, detail: "Tests pass.", needsAction: "")

        let state = state(after: [started, .sentMessage, .received(.turnSummary(summary)), success])

        #expect(state.status == .readyForReview(summary: "Tests pass."))
    }

    @Test func successWithoutSummaryIsReadyForReviewWithTheResultText() {
        let state = state(after: [started, .sentMessage, toolUse, success])

        #expect(state.status == .readyForReview(summary: "Done."))
    }

    @Test func interruptedTurnIsInterruptedNotFailed() {
        let interrupted = SessionEvent.received(.turnEnded(TurnResult(outcome: .error(subtype: "error_during_execution"))))

        let state = state(after: [started, .sentMessage, toolUse, .requestedInterrupt, interrupted])

        #expect(state.status == .interrupted)
    }

    @Test func interruptRequestOnlyCountsForTheTurnItStopped() {
        let interrupted = SessionEvent.received(.turnEnded(TurnResult(outcome: .error(subtype: "error_during_execution"))))

        let state = state(after: [
            started, .sentMessage, .requestedInterrupt, interrupted,
            .sentMessage, toolUse, success,
        ])

        #expect(state.status == .readyForReview(summary: "Done."))
    }

    @Test func interruptRequestWhileIdleIsIgnored() {
        let failure = SessionEvent.received(.turnEnded(TurnResult(outcome: .error(subtype: "error_max_turns"))))

        let state = state(after: [started, .requestedInterrupt, .sentMessage, failure])

        #expect(state.status == .turnFailed(reason: "error_max_turns"))
    }

    @Test func turnEndClearsPermissionsLeftPending() {
        let interrupted = SessionEvent.received(.turnEnded(TurnResult(outcome: .error(subtype: "error_during_execution"))))

        let state = state(after: [
            started, .sentMessage,
            .received(.permissionRequest(permission("a"))),
            .requestedInterrupt, interrupted,
        ])

        #expect(state.status == .interrupted)
        #expect(state.pendingPermissions.isEmpty)
    }

    @Test func newMessageAfterAReviewStartsWorkAgain() {
        let state = state(after: [started, .sentMessage, success, .sentMessage])

        #expect(state.status == .working)
    }

    @Test(arguments: [(Int32(0), SessionStatus.ended), (1, .failed(exitStatus: 1)), (15, .failed(exitStatus: 15))])
    func exitEndsTheSession(exitStatus: Int32, expected: SessionStatus) {
        let state = state(after: [started, .sentMessage, .received(.permissionRequest(permission("a"))), .exited(status: exitStatus)])

        #expect(state.status == expected)
        #expect(state.pendingPermissions.isEmpty)
    }

    @Test func nothingChangesAfterExit() {
        let state = state(after: [started, .exited(status: 0), .sentMessage, toolUse, success])

        #expect(state.status == .ended)
    }
}
