import Foundation

/// How to launch one Claude Code session.
public struct ClaudeCodeConfiguration: Sendable, Equatable {
    public var executable: URL
    /// Arguments placed before Claude Code's own, for a wrapper such as a shell.
    public var leadingArguments: [String]
    public var workingDirectory: URL
    /// `nil` keeps the app's own environment.
    public var environment: [String: String]?
    /// `nil` uses the model from the user's Claude Code settings.
    public var model: String?
    /// A session to continue, so that the agent keeps its earlier conversation. `nil` starts a
    /// new one.
    public var resumeSessionID: String?

    public init(
        executable: URL,
        leadingArguments: [String] = [],
        workingDirectory: URL,
        environment: [String: String]? = nil,
        model: String? = nil,
        resumeSessionID: String? = nil
    ) {
        self.executable = executable
        self.leadingArguments = leadingArguments
        self.workingDirectory = workingDirectory
        self.environment = environment
        self.model = model
        self.resumeSessionID = resumeSessionID
    }

    public var arguments: [String] {
        var arguments = leadingArguments + [
            "--print",
            "--input-format", "stream-json",
            "--output-format", "stream-json",
            "--verbose",
            // Permission requests then arrive as `can_use_tool` control requests on
            // stdout, and the app answers them on stdin.
            "--permission-prompt-tool", "stdio",
        ]
        if let model {
            arguments += ["--model", model]
        }
        if let resumeSessionID {
            arguments += ["--resume", resumeSessionID]
        }
        return arguments
    }

    /// Folders where the Claude Code installers put the `claude` command.
    public static func installDirectories(home: URL) -> [String] {
        [
            home.appending(path: ".local/bin").path(percentEncoded: false),
            home.appending(path: ".claude/local").path(percentEncoded: false),
            "/opt/homebrew/bin",
            "/usr/local/bin",
        ]
    }
}
