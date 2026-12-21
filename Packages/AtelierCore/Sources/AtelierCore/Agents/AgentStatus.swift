import Foundation

/// What the app found of one agent on this Mac.
public struct AgentStatus: Hashable, Sendable, Identifiable {
    public var kind: AgentKind
    /// The command, or `nil` when it is not installed.
    public var executable: URL?
    public var version: String?
    public var signIn: AgentSignIn

    public init(kind: AgentKind, executable: URL?, version: String? = nil, signIn: AgentSignIn = .unknown) {
        self.kind = kind
        self.executable = executable
        self.version = version
        self.signIn = signIn
    }

    public var id: AgentKind { kind }

    public var isInstalled: Bool {
        executable != nil
    }

    /// The version number at the start of `--version`'s output, such as `2.1.346` in
    /// `2.1.346 (Claude Code)`.
    public static func version(fromOutput output: String) -> String? {
        let firstLine = output.split(whereSeparator: \.isNewline).first ?? ""
        let token = firstLine.split(separator: " ").first { $0.first?.isNumber == true }
        return token.map(String.init)
    }
}
