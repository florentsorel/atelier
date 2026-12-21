import AtelierCore
import Foundation
import Observation
import os

/// A task's conversation with its agent, and the Claude Code session that carries it.
///
/// The conversation outlives its sessions: when the agent stops, what it said stays on
/// screen, and launching the task again continues below it.
@Observable
final class AgentConversation {
    /// What the task's owner must know and keep.
    enum Report {
        case stateChanged(TaskState)
        case sessionStarted(id: String)
        case journal(JournalEvent)
    }

    var draft = ""
    private(set) var transcript = Transcript()
    private(set) var machine: TaskStateMachine
    private(set) var problem: TaskProblem?
    /// The worktree is being prepared or the process launched.
    private(set) var isLaunching = false
    private(set) var model: String?

    @ObservationIgnored var onReport: (Report) -> Void = { _ in }

    private var session: ClaudeCodeSession?
    /// The current session was launched to continue the task's previous conversation.
    @ObservationIgnored private var resuming = false
    @ObservationIgnored private var listening: Task<Void, Never>?
    /// The last lines Claude Code wrote on stderr, shown if it stops on an error.
    @ObservationIgnored private var recentDiagnostics: [String] = []

    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "AgentConversation")
    /// Sent to the agent as the tool's result when the user denies a request.
    private static let denialReason = "The user denied this tool call in Atelier."

    init(state: TaskState) {
        machine = TaskStateMachine(state: state)
    }

    var isRunning: Bool { session != nil }

    /// The session's state while one runs.
    var status: SessionStatus? { isRunning ? machine.session.status : nil }

    var pendingPermissions: [PermissionRequest] {
        isRunning ? machine.session.pendingPermissions : []
    }

    var canSend: Bool {
        isRunning && draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    var canInterrupt: Bool {
        status == .working || status == .needsPermission
    }

    /// Whether the request still waits for an answer, and the user has not asked to stop the
    /// turn or the session: the agent must not get an answer it can no longer use.
    func canAnswer(_ request: PermissionRequest) -> Bool {
        isRunning && machine.session.canAnswer(requestID: request.id)
    }

    func beginLaunch() {
        isLaunching = true
        problem = nil
    }

    /// The task was archived while its launch ran.
    func cancelLaunch() {
        isLaunching = false
    }

    func failLaunch(_ problem: TaskProblem) {
        isLaunching = false
        self.problem = problem
    }

    /// Starts the session from the task's state, so that a new session does not forget
    /// where the task stands.
    func start(_ session: ClaudeCodeSession, from state: TaskState, resuming: Bool) async {
        machine = TaskStateMachine(state: state)
        recentDiagnostics = []
        model = nil
        self.resuming = resuming
        do {
            try await session.start()
        } catch {
            failLaunch(.launch(.session(error)))
            return
        }
        isLaunching = false
        self.session = session
        if resuming {
            transcript.appendNotice(String(localized: "The agent continues its previous conversation.", comment: "Transcript notice when a task's session is resumed."))
        }
        apply(.launched)
        listening = Task { [weak self] in
            for await output in session.output {
                self?.handle(output)
            }
        }
    }

    func send() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let session, text.isEmpty == false else { return }
        draft = ""
        problem = nil
        onReport(.journal(.messageSent(text: text)))
        apply(.sentMessage)
        transcript.appendUser(text)
        do {
            try await session.send(text)
        } catch {
            problem = .session(error)
        }
    }

    func answer(_ request: PermissionRequest, allow: Bool) async {
        guard let session, canAnswer(request) else { return }
        let decision: PermissionDecision = allow ? .allow : .deny(reason: Self.denialReason)
        onReport(.journal(.permissionDecided(toolName: request.toolName, command: request.exactAction, decision: decision)))
        apply(.answeredPermission(requestID: request.id))
        transcript.appendDecision(on: request, allowed: allow)
        do {
            try await session.answer(request, with: decision)
        } catch {
            problem = .session(error)
        }
    }

    func interrupt() async {
        guard let session, canInterrupt else { return }
        apply(.requestedInterrupt)
        do {
            try await session.interrupt()
        } catch {
            problem = .session(error)
        }
    }

    func stop() async {
        guard let session else { return }
        apply(.requestedStop)
        await session.terminate()
    }

    /// Stops the session and waits for its exit. A session still there after `grace` is
    /// killed with the tools it started. Returns whether the exit was seen: until then the
    /// agent may still act in the worktree.
    func end(grace: Duration) async -> Bool {
        guard let session else { return true }
        await stop()
        await waitUntilEnded(timeout: grace)
        guard isRunning else { return true }
        Self.logger.warning("The agent did not stop after \(grace, privacy: .public): killing it")
        await session.kill()
        await waitUntilEnded(timeout: .seconds(5))
        return isRunning == false
    }

    /// Waits until the session has exited and its end is reported, or until `timeout`.
    func waitUntilEnded(timeout: Duration) async {
        guard let listening else { return }
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await listening.value }
            group.addTask { try? await Task.sleep(for: timeout) }
            await group.next()
            group.cancelAll()
        }
    }

    private func apply(_ event: SessionEvent) {
        let before = machine.state
        machine.apply(.session(event))
        if machine.state != before {
            onReport(.stateChanged(machine.state))
        }
    }

    private func handle(_ output: SessionOutput) {
        switch output {
        case .message(let message):
            apply(.received(message))
            record(message)
        case .undecodableLine(let line, let error):
            Self.logger.warning("Undecodable line (\(String(describing: error), privacy: .public)): \(line, privacy: .private)")
        case .diagnostic(let line):
            Self.logger.debug("Claude Code: \(line, privacy: .private)")
            recentDiagnostics = Array((recentDiagnostics + [line]).suffix(4))
        case .exited(let status):
            let stopRequested = machine.session.stopRequested
            apply(.exited(status: status))
            session = nil
            listening = nil
            transcript.appendNotice(exitNotice(status: status, stopRequested: stopRequested))
            if machine.session.failedToResume(resuming: resuming) {
                problem = .resumeFailed
            }
        }
    }

    private func record(_ message: StreamMessage) {
        transcript.append(message)
        switch message {
        case .sessionStarted(let info):
            if model == nil {
                model = info.model
            }
            onReport(.sessionStarted(id: info.sessionID))
        case .turnEnded(let result):
            if machine.session.status == .interrupted {
                transcript.appendNotice(String(localized: "You stopped the turn.", comment: "Transcript notice after the user interrupts the agent."))
            } else if case .error(let subtype) = result.outcome {
                transcript.appendNotice(String(localized: "The turn stopped: \(subtype).", comment: "Transcript notice when a turn ends on an error. The argument is Claude Code's error code."))
            }
        default:
            break
        }
    }

    private func exitNotice(status: Int32, stopRequested: Bool) -> String {
        if stopRequested {
            return String(localized: "You stopped the agent.", comment: "Transcript notice after the user stops the session.")
        }
        if status == 0 {
            return String(localized: "The session ended.", comment: "Transcript notice when the Claude Code process exits normally.")
        }
        let notice = String(localized: "The session stopped with status \(status).", comment: "Transcript notice when the Claude Code process exits with an error. The argument is the exit status.")
        guard recentDiagnostics.isEmpty == false else { return notice }
        return notice + "\n" + recentDiagnostics.joined(separator: "\n")
    }
}
