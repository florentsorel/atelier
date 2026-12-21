import Foundation

/// Runs Git commands in a repository, one process per command.
public actor GitClient {
    public let executable: URL
    private let environment: [String: String]?

    /// `environment` `nil` keeps the app's own environment.
    public init(executable: URL, environment: [String: String]? = nil) {
        self.executable = executable
        self.environment = environment
    }

    /// Runs `git -C directory arguments`, whatever its exit status.
    public func run(_ arguments: [String], in directory: URL) async throws(GitError) -> GitOutput {
        let process = Process()
        process.executableURL = executable
        process.arguments = ["-C", directory.path(percentEncoded: false)] + arguments
        var environment = environment ?? ProcessInfo.processInfo.environment
        // Nobody can answer a credential prompt: fail instead of waiting for one.
        environment["GIT_TERMINAL_PROMPT"] = "0"
        process.environment = environment
        let standardOutput = Pipe()
        let standardError = Pipe()
        process.standardInput = FileHandle.nullDevice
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
            throw .launchFailed(executable: executable.path(percentEncoded: false), reason: error.localizedDescription)
        }
        let processID = process.processIdentifier

        return await withTaskCancellationHandler {
            async let output = Self.text(from: standardOutput.fileHandleForReading)
            async let errors = Self.text(from: standardError.fileHandleForReading)
            var status: Int32 = -1
            for await exitStatus in exitStatuses {
                status = exitStatus
            }
            return GitOutput(status: status, standardOutput: await output, standardError: await errors)
        } onCancel: {
            kill(processID, SIGTERM)
        }
    }

    /// Runs the command and returns what it printed, or throws Git's message if it fails.
    @discardableResult
    public func check(_ arguments: [String], in directory: URL) async throws(GitError) -> String {
        let output = try await run(arguments, in: directory)
        guard output.status == 0 else {
            let message = output.standardError.isEmpty ? output.standardOutput : output.standardError
            throw .failed(
                command: (["git"] + arguments).joined(separator: " "),
                status: output.status,
                message: message.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
        return output.standardOutput
    }

    private static func text(from handle: FileHandle) async -> String {
        var data = Data()
        for await chunk in handle.chunks() {
            data.append(chunk)
        }
        return String(decoding: data, as: UTF8.self)
    }
}
