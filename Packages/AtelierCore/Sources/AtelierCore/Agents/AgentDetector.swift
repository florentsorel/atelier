import Foundation

/// Finds the agents installed on this Mac and asks each one whether it is signed in. It runs
/// only commands that report: `--version` and Claude Code's `auth status`. It never starts a
/// sign-in.
public struct AgentDetector: Sendable {
    private let environment: [String: String]
    private let home: URL
    private let locator: ExecutableLocator
    private let runner: CommandRunner
    private let fileExists: @Sendable (URL) -> Bool

    /// `environment` is the login shell's: its `PATH` is where the user's commands are.
    public init(
        environment: [String: String],
        home: URL,
        locator: ExecutableLocator = ExecutableLocator(),
        runner: CommandRunner = CommandRunner(),
        fileExists: @escaping @Sendable (URL) -> Bool = { FileManager.default.fileExists(atPath: $0.path(percentEncoded: false)) }
    ) {
        self.environment = environment
        self.home = home
        self.locator = locator
        self.runner = runner
        self.fileExists = fileExists
    }

    public func locate(_ kind: AgentKind) -> URL? {
        locator.locate(kind.command, searchPath: environment["PATH"], fallbackDirectories: kind.installDirectories(home: home))
    }

    public func detectAll() async -> [AgentStatus] {
        await withTaskGroup(of: AgentStatus.self) { group in
            for kind in AgentKind.allCases {
                group.addTask { await detect(kind) }
            }
            var statuses: [AgentStatus] = []
            for await status in group {
                statuses.append(status)
            }
            return AgentKind.allCases.compactMap { kind in statuses.first { $0.kind == kind } }
        }
    }

    public func detect(_ kind: AgentKind) async -> AgentStatus {
        guard let executable = locate(kind) else {
            return AgentStatus(kind: kind, executable: nil, signIn: .unknown)
        }
        async let versionOutput = runner.run(executable, ["--version"], environment: environment)
        async let signIn = signIn(of: kind, executable: executable)
        let version = await versionOutput.flatMap { AgentStatus.version(fromOutput: $0.standardOutput) }
        return AgentStatus(kind: kind, executable: executable, version: version, signIn: await signIn)
    }

    private func signIn(of kind: AgentKind, executable: URL) async -> AgentSignIn {
        switch kind {
        case .claudeCode:
            guard let output = await runner.run(executable, ["auth", "status", "--json"], environment: environment) else {
                return .unknown
            }
            return AgentSignInReading.claudeCode(statusOutput: output.standardOutput)
        case .geminiCLI:
            return AgentSignInReading.geminiCLI(
                environment: environment,
                hasSavedGoogleAccount: fileExists(AgentSignInReading.geminiSavedAccount(home: home))
            )
        }
    }
}
