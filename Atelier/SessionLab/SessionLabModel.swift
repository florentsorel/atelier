import AtelierCore
import Foundation
import Observation
import os

/// Drives one Claude Code session for the phase 0 check: launch it in a folder, follow
/// its events, answer its permission requests, send it messages during a turn.
@Observable
final class SessionLabModel {
    var workingDirectory: URL?
    var draft = ""
    private(set) var state = SessionState()
    private(set) var transcript: [TranscriptEntry] = []
    private(set) var problem: SessionLabProblem?
    private(set) var isLaunching = false
    /// Whether a session was launched in this window, so that its state is worth showing.
    private(set) var hasLaunched = false

    private var session: ClaudeCodeSession?
    private var listening: Task<Void, Never>?
    private var hasReportedSession = false
    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "SessionLab")

    /// Sent to the agent as the tool's result when the user denies a request.
    private static let denialReason = "The user denied this tool call in Atelier."

    var isRunning: Bool { session != nil }

    var canStart: Bool { workingDirectory != nil && isRunning == false && isLaunching == false }

    var canSend: Bool {
        isRunning && draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    var canInterrupt: Bool {
        isRunning && (state.status == .working || state.status == .needsPermission)
    }

    func start() async {
        guard let workingDirectory, canStart else { return }
        isLaunching = true
        defer { isLaunching = false }
        problem = nil
        transcript = []
        state = SessionState()
        hasReportedSession = false

        let shell = URL(filePath: ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh")
        let environment = await LoginShellEnvironment.load(shell: shell) ?? ProcessInfo.processInfo.environment
        let locator = ExecutableLocator()
        guard let executable = locator.locate(
            "claude",
            searchPath: environment["PATH"],
            fallbackDirectories: ClaudeCodeConfiguration.installDirectories(home: .homeDirectory)
        ) else {
            problem = .claudeNotFound
            return
        }

        let session = ClaudeCodeSession(configuration: ClaudeCodeConfiguration(
            executable: executable,
            workingDirectory: workingDirectory,
            environment: environment
        ))
        do {
            try await session.start()
        } catch {
            problem = SessionLabProblem(error)
            return
        }
        self.session = session
        hasLaunched = true
        state.apply(.launched)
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
        state.apply(.sentMessage)
        transcript.append(TranscriptEntry(kind: .user(text)))
        do {
            try await session.send(text)
        } catch {
            problem = SessionLabProblem(error)
        }
    }

    func answer(_ request: PermissionRequest, allow: Bool) async {
        guard let session else { return }
        state.apply(.answeredPermission(requestID: request.id))
        transcript.append(TranscriptEntry(kind: .permissionAnswered(request, allowed: allow)))
        do {
            try await session.answer(request, with: allow ? .allow : .deny(reason: Self.denialReason))
        } catch {
            problem = SessionLabProblem(error)
        }
    }

    func interrupt() async {
        guard let session, canInterrupt else { return }
        state.apply(.requestedInterrupt)
        do {
            try await session.interrupt()
        } catch {
            problem = SessionLabProblem(error)
        }
    }

    func stop() async {
        guard let session else { return }
        state.apply(.requestedStop)
        await session.terminate()
    }

    private func handle(_ output: SessionOutput) {
        switch output {
        case .message(let message):
            state.apply(.received(message))
            record(message)
        case .undecodableLine(let line, let error):
            Self.logger.warning("Undecodable line (\(String(describing: error), privacy: .public)): \(line, privacy: .private)")
        case .diagnostic(let line):
            Self.logger.debug("Claude Code: \(line, privacy: .private)")
        case .exited(let status):
            state.apply(.exited(status: status))
            session = nil
            listening = nil
            let notice = status == 0
                ? String(localized: "The session ended.", comment: "Transcript notice when the Claude Code process exits normally.")
                : String(localized: "The session stopped with status \(status).", comment: "Transcript notice when the Claude Code process exits with an error. The argument is the exit status.")
            transcript.append(TranscriptEntry(kind: .notice(notice)))
        }
    }

    private func record(_ message: StreamMessage) {
        switch message {
        case .sessionStarted(let info) where hasReportedSession == false:
            hasReportedSession = true
            let model = info.model ?? "?"
            transcript.append(TranscriptEntry(kind: .notice(
                String(localized: "Session started with \(model).", comment: "Transcript notice when Claude Code reports its session. The argument is the model name.")
            )))
        case .assistant(let blocks):
            for block in blocks {
                switch block {
                case .text(let text): transcript.append(TranscriptEntry(kind: .assistant(text)))
                case .toolUse(let toolUse): transcript.append(TranscriptEntry(kind: .toolUse(toolUse)))
                }
            }
        case .toolResults(let results):
            transcript += results.map { TranscriptEntry(kind: .toolResult($0)) }
        case .turnEnded(let result):
            if state.status == .interrupted {
                transcript.append(TranscriptEntry(kind: .notice(
                    String(localized: "You stopped the turn.", comment: "Transcript notice after the user interrupts the agent.")
                )))
            } else if case .error(let subtype) = result.outcome {
                transcript.append(TranscriptEntry(kind: .notice(
                    String(localized: "The turn stopped: \(subtype).", comment: "Transcript notice when a turn ends on an error. The argument is Claude Code's error code.")
                )))
            }
        default:
            break
        }
    }
}
