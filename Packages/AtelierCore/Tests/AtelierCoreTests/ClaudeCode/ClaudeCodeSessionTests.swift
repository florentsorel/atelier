@testable import AtelierCore
import Foundation
import Testing

@Suite(.tags(.process), .timeLimit(.minutes(1)))
struct ClaudeCodeSessionTests {
    private let configuration: ClaudeCodeConfiguration

    init() throws {
        let script = try #require(Bundle.module.url(forResource: "fake-claude", withExtension: "sh", subdirectory: "Fixtures"))
        configuration = ClaudeCodeConfiguration(
            executable: URL(filePath: "/bin/sh"),
            leadingArguments: [script.path(percentEncoded: false)],
            workingDirectory: FileManager.default.temporaryDirectory
        )
    }

    @Test func drivesATurnWithAPermissionThenExits() async throws {
        let session = ClaudeCodeSession(configuration: configuration)
        var outputs = session.output.makeAsyncIterator()
        var state = SessionState()

        try await session.start()
        _ = await next(&outputs, into: &state) { $0 == .ready }

        try await session.send("Say hello")
        state.apply(.sentMessage)
        let request = try #require(await next(&outputs, into: &state) { $0 == .needsPermission }.pendingPermissions.first)
        #expect(request.command == "echo hello")

        try await session.answer(request, with: .allow)
        state.apply(.answeredPermission(requestID: request.id))
        let reviewed = await next(&outputs, into: &state) { if case .readyForReview = $0 { true } else { false } }
        #expect(reviewed.status == .readyForReview(summary: "Done."))

        await session.endInput()
        let ended = await next(&outputs, into: &state) { $0.isTerminal }
        #expect(ended.status == .ended)
    }

    @Test func outputEndsAfterTheExit() async throws {
        let session = ClaudeCodeSession(configuration: configuration)

        try await session.start()
        await session.endInput()

        var last: SessionOutput?
        for await output in session.output {
            last = output
        }
        #expect(last == .exited(status: 0))
    }

    @Test func stderrLinesAreReportedAsDiagnostics() async throws {
        let session = ClaudeCodeSession(configuration: configuration)

        try await session.start()
        await session.endInput()

        var diagnostics: [String] = []
        for await output in session.output {
            if case .diagnostic(let line) = output {
                diagnostics.append(line)
            }
        }
        #expect(diagnostics.contains("fake claude: input closed"))
    }

    @Test func terminatedSessionFails() async throws {
        let session = ClaudeCodeSession(configuration: configuration)
        var outputs = session.output.makeAsyncIterator()
        var state = SessionState()

        try await session.start()
        _ = await next(&outputs, into: &state) { $0 == .ready }
        await session.terminate()

        let failed = await next(&outputs, into: &state) { $0.isTerminal }
        #expect(failed.status == .failed(exitStatus: SIGTERM))
    }

    @Test func killEndsASessionThatIgnoresTerminateAndItsTools() async throws {
        // Ignores SIGTERM like a stuck agent, and starts a "tool" that keeps its output open.
        let stubborn = ClaudeCodeConfiguration(
            executable: URL(filePath: "/bin/sh"),
            leadingArguments: ["-c", "trap '' TERM; sleep 60 & echo \"tool $!\"; wait"],
            workingDirectory: FileManager.default.temporaryDirectory
        )
        let session = ClaudeCodeSession(configuration: stubborn)
        var outputs = session.output.makeAsyncIterator()
        try await session.start()

        var tool: pid_t?
        while tool == nil, let output = await outputs.next() {
            if case .undecodableLine(let line, _) = output, line.hasPrefix("tool ") {
                tool = pid_t(line.dropFirst("tool ".count))
            }
        }
        let toolPID = try #require(tool)

        await session.terminate()
        try await Task.sleep(for: .milliseconds(300))
        #expect(Darwin.kill(toolPID, 0) == 0)

        await session.kill()
        var exit: Int32?
        while let output = await outputs.next() {
            if case .exited(let status) = output {
                exit = status
            }
        }
        #expect(exit == SIGKILL)
        #expect(await processEnds(toolPID, within: .seconds(2)))
    }

    /// A killed process stays visible to `kill(pid, 0)` until it is reaped, and the tool's
    /// parent dies with it, so launchd reaps it a moment after the session's exit.
    private func processEnds(_ pid: pid_t, within limit: Duration) async -> Bool {
        let deadline = ContinuousClock.now + limit
        while ContinuousClock.now < deadline {
            if Darwin.kill(pid, 0) == -1 {
                return true
            }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return Darwin.kill(pid, 0) == -1
    }

    @Test func startingTwiceThrows() async throws {
        let session = ClaudeCodeSession(configuration: configuration)
        try await session.start()

        await #expect(throws: ClaudeCodeSessionError.alreadyStarted) {
            try await session.start()
        }
        await session.terminate()
    }

    @Test func sendingBeforeStartThrows() async {
        let session = ClaudeCodeSession(configuration: configuration)

        await #expect(throws: ClaudeCodeSessionError.notRunning) {
            try await session.send("Hello")
        }
    }

    @Test func missingExecutableFailsToLaunch() async {
        var configuration = configuration
        configuration.executable = URL(filePath: "/nonexistent/claude")
        let session = ClaudeCodeSession(configuration: configuration)

        do {
            try await session.start()
            Issue.record("Expected the launch to fail.")
        } catch .launchFailed(let executable, _) {
            #expect(executable == "/nonexistent/claude")
        } catch {
            Issue.record("Wrong error thrown: \(error)")
        }
    }

    /// Applies outputs to `state` until its status matches, and returns the state then.
    private func next(
        _ outputs: inout AsyncStream<SessionOutput>.Iterator,
        into state: inout SessionState,
        until matches: (SessionStatus) -> Bool,
        sourceLocation: SourceLocation = #_sourceLocation
    ) async -> SessionState {
        while let output = await outputs.next(isolation: #isolation) {
            switch output {
            case .message(let message):
                state.apply(.received(message))
            case .exited(let status):
                state.apply(.exited(status: status))
            case .undecodableLine(let line, let error):
                Issue.record("Undecodable line \(line): \(error)", sourceLocation: sourceLocation)
            case .diagnostic:
                break
            }
            if matches(state.status) {
                return state
            }
        }
        Issue.record("The output ended with the status \(state.status).", sourceLocation: sourceLocation)
        return state
    }
}
