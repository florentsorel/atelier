import Foundation

/// What a terminal runs, where, and with which environment.
public struct TerminalLaunch: Sendable, Equatable {
    public var executable: URL
    /// The program's name as it sees it. A leading dash tells a shell it is a login shell.
    public var argumentZero: String
    public var arguments: [String]
    public var environment: [String: String]
    public var directory: URL

    public init(executable: URL, argumentZero: String, arguments: [String] = [], environment: [String: String], directory: URL) {
        self.executable = executable
        self.argumentZero = argumentZero
        self.arguments = arguments
        self.environment = environment
        self.directory = directory
    }

    /// What the terminal tells the programs it runs, in place of whatever the app's own
    /// environment said about the terminal it came from.
    static let terminalVariables: [String: String] = [
        "TERM": "xterm-256color",
        "COLORTERM": "truecolor",
        "TERM_PROGRAM": "Atelier",
    ]

    /// Variables that describe another shell or another terminal. A new shell sets the ones it
    /// needs again; copied, they would point at the shell that read the login environment.
    static let droppedVariables: Set<String> = [
        "SHLVL", "PWD", "OLDPWD", "_", "TERM_PROGRAM_VERSION", "TERM_SESSION_ID",
        "LINES", "COLUMNS", "ITERM_SESSION_ID", "WINDOWID",
    ]

    /// The user's login shell in `directory`, as Terminal opens it: a login shell that reads the
    /// user's startup files. It starts from the login environment the app read once, so that
    /// the shell, the agents and Git agree on `PATH` and the user's settings.
    ///
    /// - Parameters:
    ///   - accountShell: the shell of the user's account, used when the login environment
    ///     names none.
    ///   - localeIdentifier: the user's language and region, such as `fr_FR`. A shell started
    ///     without a locale treats every non-ASCII character as bytes.
    public static func loginShell(
        in directory: URL,
        loginEnvironment: [String: String],
        accountShell: String?,
        localeIdentifier: String
    ) -> TerminalLaunch {
        let shellPath = [loginEnvironment["SHELL"], accountShell]
            .compactMap { $0 }
            .first { $0.hasPrefix("/") } ?? "/bin/zsh"
        let shell = URL(filePath: shellPath)

        var environment = loginEnvironment.filter { droppedVariables.contains($0.key) == false }
        environment.merge(terminalVariables) { _, terminal in terminal }
        environment["SHELL"] = shellPath
        environment["PWD"] = directory.path(percentEncoded: false)
        if hasCharacterEncoding(environment) == false {
            environment["LANG"] = "\(localeIdentifier.isEmpty ? "en_US" : localeIdentifier).UTF-8"
        }

        return TerminalLaunch(
            executable: shell,
            argumentZero: "-" + shell.lastPathComponent,
            environment: environment,
            directory: directory
        )
    }

    /// Whether one of the variables that set the character encoding is there. `LC_ALL` wins
    /// over `LC_CTYPE`, which wins over `LANG`.
    private static func hasCharacterEncoding(_ environment: [String: String]) -> Bool {
        ["LC_ALL", "LC_CTYPE", "LANG"].contains { environment[$0]?.isEmpty == false }
    }
}
