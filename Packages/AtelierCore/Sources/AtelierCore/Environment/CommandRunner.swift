import Foundation

/// Runs a short command, such as `claude --version`, and returns what it printed. Nobody can
/// answer it: its input is empty, and it is killed with everything it started after a timeout.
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
        guard let ending = await GroupedProcess.run(executable, arguments, environment: environment, timeout: timeout),
              let status = ending.status
        else { return nil }
        return Output(status: status, standardOutput: String(decoding: ending.output, as: UTF8.self))
    }
}
