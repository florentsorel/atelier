import Foundation

/// A coding agent the app knows how to look for.
public enum AgentKind: String, CaseIterable, Hashable, Codable, Sendable {
    case claudeCode
    case geminiCLI

    /// The command the user runs in a terminal, looked for in the login shell's `PATH`.
    public var command: String {
        switch self {
        case .claudeCode: "claude"
        case .geminiCLI: "gemini"
        }
    }

    /// Version 1 drives Claude Code only: its JSON stream was checked in phase 0. Gemini CLI is
    /// detected so that the user sees it, and waits for its own spike before tasks can use it.
    public var canBeDriven: Bool {
        self == .claudeCode
    }

    /// Folders the installers use, searched after `PATH`, for a shell whose startup files could
    /// not be read.
    public func installDirectories(home: URL) -> [String] {
        switch self {
        case .claudeCode:
            ClaudeCodeConfiguration.installDirectories(home: home)
        case .geminiCLI:
            [
                "/opt/homebrew/bin",
                "/usr/local/bin",
                home.appending(path: ".npm-global/bin").path(percentEncoded: false),
            ]
        }
    }
}
