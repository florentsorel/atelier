import Foundation

/// Runs a short command, such as `claude --version`, and returns what it printed. Nobody can
/// answer it: its input is empty, and it is killed after a timeout.
public struct CommandRunner: Sendable {
    public struct Output: Hashable, Sendable {
        public var status: Int32
        public var standardOutput: String
    }

    public init() {}

    /// `nil` if the command could not start, did not finish within `timeout`, or was ended by a
    /// signal.
    @concurrent
    public func run(
        _ executable: URL,
        _ arguments: [String],
        environment: [String: String]?,
        timeout: Duration = .seconds(10)
    ) async -> Output? {
        // The output goes to a file rather than a pipe: a process the command started can keep
        // a pipe open after the command exits, and reading it to its end would then wait for
        // that process too.
        let outputURL = URL.temporaryDirectory.appending(path: "atelier-command-\(UUID().uuidString)")
        guard FileManager.default.createFile(atPath: outputURL.path(percentEncoded: false), contents: nil),
              let outputFile = try? FileHandle(forWritingTo: outputURL)
        else { return nil }
        defer {
            try? outputFile.close()
            try? FileManager.default.removeItem(at: outputURL)
        }

        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.environment = environment
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = outputFile
        process.standardError = FileHandle.nullDevice

        // `nil` for a command ended by a signal, such as the timeout's kill.
        let (exitStatuses, exitContinuation) = AsyncStream<Int32?>.makeStream(bufferingPolicy: .bufferingNewest(1))
        process.terminationHandler = { process in
            exitContinuation.yield(process.terminationReason == .exit ? process.terminationStatus : nil)
            exitContinuation.finish()
        }
        do {
            try process.run()
        } catch {
            return nil
        }
        let processID = process.processIdentifier

        let status: Int32? = await withTaskGroup(of: Int32?.self) { group in
            group.addTask {
                var status: Int32?
                for await exitStatus in exitStatuses {
                    status = exitStatus
                }
                return status
            }
            group.addTask {
                try? await Task.sleep(for: timeout)
                if Task.isCancelled == false {
                    kill(processID, SIGKILL)
                }
                return nil
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first
        }
        guard let status, let data = try? Data(contentsOf: outputURL) else { return nil }
        return Output(status: status, standardOutput: String(decoding: data, as: UTF8.self))
    }
}
