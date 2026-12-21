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
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.environment = environment
        let output = Pipe()
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = output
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
        let reader = output.fileHandleForReading

        return await withTaskGroup(of: Output?.self) { group in
            group.addTask {
                var data = Data()
                for await chunk in reader.chunks() {
                    data.append(chunk)
                }
                var status: Int32?
                for await exitStatus in exitStatuses {
                    status = exitStatus
                }
                guard let status else { return nil }
                return Output(status: status, standardOutput: String(decoding: data, as: UTF8.self))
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
    }
}
