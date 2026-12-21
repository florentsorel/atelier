import Foundation

/// Reads the environment the user gets in a terminal: `PATH`, API keys, tool settings.
///
/// Agents run commands (`git`, `swift`, `npm`) that need it, and an app launched from
/// the Finder only gets a minimal environment.
public enum LoginShellEnvironment {
    private static let marker = "__ATELIER_ENVIRONMENT__"

    /// The command run by the shell. The markers keep the environment apart from
    /// anything the user's startup files print.
    static let command = "printf '\(marker)'; /usr/bin/env -0; printf '\(marker)'"

    /// Runs the user's shell as an interactive login shell, so that both its profile
    /// and its rc file are read, and returns its environment. Returns `nil` if the
    /// shell fails or takes longer than `timeout`. A job the startup files leave running in
    /// the background does not delay it.
    @concurrent
    public static func load(shell: URL, timeout: Duration = .seconds(10)) async -> [String: String]? {
        let ending = await GroupedProcess.run(shell, ["-l", "-i", "-c", command], environment: nil, timeout: timeout)
        return ending.flatMap { parse($0.output) }
    }

    /// Extracts the variables printed by `env -0` between the two markers.
    public static func parse(_ output: Data) -> [String: String]? {
        let text = String(decoding: output, as: UTF8.self)
        guard let start = text.range(of: marker),
              let end = text.range(of: marker, range: start.upperBound..<text.endIndex)
        else { return nil }

        var environment: [String: String] = [:]
        for entry in text[start.upperBound..<end.lowerBound].split(separator: "\0") {
            guard let separator = entry.firstIndex(of: "=") else { continue }
            let name = String(entry[..<separator])
            guard name.isEmpty == false else { continue }
            environment[name] = String(entry[entry.index(after: separator)...])
        }
        return environment
    }
}
