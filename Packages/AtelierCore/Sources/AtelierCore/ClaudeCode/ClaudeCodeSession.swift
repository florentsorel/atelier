import Foundation
import os

/// One Claude Code process, driven over its JSON event stream.
///
/// Read `output` to follow the session. It ends with `.exited` once the process is gone.
public actor ClaudeCodeSession {
    public nonisolated let output: AsyncStream<SessionOutput>

    private static let logger = Logger(subsystem: "local.atelier.AtelierCore", category: "ClaudeCodeSession")

    private let configuration: ClaudeCodeConfiguration
    private let continuation: AsyncStream<SessionOutput>.Continuation
    private var hasStarted = false
    private var process: Process?
    private var input: FileHandle?

    public init(configuration: ClaudeCodeConfiguration) {
        self.configuration = configuration
        (output, continuation) = AsyncStream.makeStream(bufferingPolicy: .unbounded)
    }

    public func start() throws(ClaudeCodeSessionError) {
        guard hasStarted == false else { throw .alreadyStarted }
        hasStarted = true

        let process = Process()
        process.executableURL = configuration.executable
        process.arguments = configuration.arguments
        process.currentDirectoryURL = configuration.workingDirectory
        if let environment = configuration.environment {
            process.environment = environment
        }
        let standardInput = Pipe()
        let standardOutput = Pipe()
        let standardError = Pipe()
        process.standardInput = standardInput
        process.standardOutput = standardOutput
        process.standardError = standardError

        let (exitStatuses, exitContinuation) = AsyncStream<Int32>.makeStream(bufferingPolicy: .bufferingNewest(1))
        process.terminationHandler = { process in
            exitContinuation.yield(process.terminationStatus)
            exitContinuation.finish()
        }

        do {
            try process.run()
        } catch {
            continuation.finish()
            throw .launchFailed(
                executable: configuration.executable.path(percentEncoded: false),
                reason: error.localizedDescription
            )
        }

        let input = standardInput.fileHandleForWriting
        // Writing to a pipe whose reader has exited raises SIGPIPE, which would kill the
        // app. With this flag the write fails with EPIPE instead.
        _ = fcntl(input.fileDescriptor, F_SETNOSIGPIPE, 1)
        self.process = process
        self.input = input

        let messages = standardOutput.fileHandleForReading
        let diagnostics = standardError.fileHandleForReading
        let diagnosticsRead = Task { await self.readDiagnostics(from: diagnostics) }
        Task { await self.readMessages(from: messages, exitStatuses: exitStatuses, thenWaitFor: diagnosticsRead) }

        try write(.initialize(requestID: UUID().uuidString))
    }

    /// Sends a message from the user. During a turn, the agent takes it into that turn.
    public func send(_ text: String) throws(ClaudeCodeSessionError) {
        try write(.userText(text))
    }

    public func answer(_ request: PermissionRequest, with decision: PermissionDecision) throws(ClaudeCodeSessionError) {
        try write(.permissionDecision(request, decision))
    }

    /// Stops the current turn. The session stays open for the next message.
    public func interrupt() throws(ClaudeCodeSessionError) {
        try write(.interrupt(requestID: UUID().uuidString))
    }

    /// Closes the input. Claude Code finishes the current turn, then exits.
    public func endInput() {
        do {
            try input?.close()
        } catch {
            Self.logger.error("Closing the session input failed: \(error.localizedDescription, privacy: .public)")
        }
        input = nil
    }

    /// Asks the process to stop (SIGTERM). Claude Code then ends its tools and exits.
    public func terminate() {
        process?.terminate()
    }

    /// Kills the process and every process it started (SIGKILL), for a session that did not
    /// exit after `terminate()`. Its tools would otherwise outlive it, and keep its output
    /// open so that `.exited` never comes. The process is paused first, so that it cannot
    /// start a tool while its children are listed.
    public func kill() {
        guard let process, process.isRunning else { return }
        let pid = process.processIdentifier
        Darwin.kill(pid, SIGSTOP)
        for child in ProcessTree.descendants(of: pid) {
            Darwin.kill(child, SIGKILL)
        }
        Darwin.kill(pid, SIGKILL)
    }

    private func write(_ message: OutboundMessage) throws(ClaudeCodeSessionError) {
        guard let input else { throw .notRunning }
        let line: Data
        do {
            line = try message.encodedLine()
        } catch {
            throw .encodingFailed(reason: error.reason)
        }
        do {
            try input.write(contentsOf: line)
        } catch {
            throw .writeFailed(reason: error.localizedDescription)
        }
    }

    /// Reads the event stream, then ends the output once the process has exited and its last
    /// diagnostics are read, so that no stderr line comes after `.exited`.
    private func readMessages(from handle: FileHandle, exitStatuses: AsyncStream<Int32>, thenWaitFor diagnosticsRead: Task<Void, Never>) async {
        for await line in handle.lines() where line.isEmpty == false {
            receive(line)
        }

        var status: Int32 = -1
        for await exitStatus in exitStatuses {
            status = exitStatus
        }
        await diagnosticsRead.value
        process = nil
        input = nil
        continuation.yield(.exited(status: status))
        continuation.finish()
    }

    private func receive(_ line: String) {
        let message: StreamMessage
        do {
            message = try StreamDecoder.decode(line)
        } catch {
            continuation.yield(.undecodableLine(line, error))
            return
        }
        if case .unsupportedControlRequest(let requestID, let subtype) = message {
            Self.logger.info("Declining the unsupported control request \(subtype, privacy: .public)")
            do {
                try write(.unsupportedControlRequest(requestID: requestID))
            } catch {
                Self.logger.error("Declining a control request failed: \(String(describing: error), privacy: .public)")
            }
        }
        continuation.yield(.message(message))
    }

    private func readDiagnostics(from handle: FileHandle) async {
        for await line in handle.lines() {
            continuation.yield(.diagnostic(line))
        }
    }
}
