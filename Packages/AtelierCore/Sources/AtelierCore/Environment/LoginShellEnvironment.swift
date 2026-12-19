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
    /// shell fails or takes longer than `timeout`.
    @concurrent
    public static func load(shell: URL, timeout: Duration = .seconds(10)) async -> [String: String]? {
        let process = Process()
        process.executableURL = shell
        process.arguments = ["-l", "-i", "-c", command]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return nil
        }
        let processID = process.processIdentifier
        let reader = output.fileHandleForReading

        let data = await withTaskGroup(of: Data?.self) { group in
            group.addTask {
                var data = Data()
                for await chunk in reader.chunks() {
                    data.append(chunk)
                }
                return data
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
        process.waitUntilExit()
        return data.flatMap(parse)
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
