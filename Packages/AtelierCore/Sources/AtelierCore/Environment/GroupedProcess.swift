import Foundation

/// Runs a command in a process group of its own, its input empty and its output in a file.
/// The group lets a timeout end the command and everything it started, such as a background
/// job of the user's shell startup files. The file lets a process the command leaves running
/// keep its output open without holding the reader.
enum GroupedProcess {
    struct Ending: Sendable {
        /// `nil` when the command was ended by a signal.
        var status: Int32?
        var output: Data
    }

    /// `nil` if the command could not start or did not finish within `timeout`.
    @concurrent
    static func run(
        _ executable: URL,
        _ arguments: [String],
        environment: [String: String]?,
        timeout: Duration
    ) async -> Ending? {
        let outputPath = URL.temporaryDirectory
            .appending(path: "atelier-command-\(UUID().uuidString)")
            .path(percentEncoded: false)
        defer { unlink(outputPath) }

        guard let processID = spawn(executable.path(percentEncoded: false), arguments, environment: environment, outputPath: outputPath) else {
            return nil
        }
        guard let status = await waitForExit(of: processID, timeout: timeout) else {
            return nil
        }
        let output = FileManager.default.contents(atPath: outputPath) ?? Data()
        // A status whose low seven bits are zero is a normal exit; the code is in the next byte.
        let exitStatus: Int32? = status & 0x7F == 0 ? (status >> 8) & 0xFF : nil
        return Ending(status: exitStatus, output: output)
    }

    private static func spawn(_ path: String, _ arguments: [String], environment: [String: String]?, outputPath: String) -> pid_t? {
        var fileActions: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&fileActions)
        defer { posix_spawn_file_actions_destroy(&fileActions) }
        posix_spawn_file_actions_addopen(&fileActions, STDIN_FILENO, "/dev/null", O_RDONLY, 0)
        posix_spawn_file_actions_addopen(&fileActions, STDOUT_FILENO, outputPath, O_WRONLY | O_CREAT | O_TRUNC, 0o600)
        posix_spawn_file_actions_addopen(&fileActions, STDERR_FILENO, "/dev/null", O_WRONLY, 0)

        var attributes: posix_spawnattr_t?
        posix_spawnattr_init(&attributes)
        defer { posix_spawnattr_destroy(&attributes) }
        posix_spawnattr_setflags(&attributes, Int16(POSIX_SPAWN_SETPGROUP | POSIX_SPAWN_CLOEXEC_DEFAULT))
        posix_spawnattr_setpgroup(&attributes, 0)

        let argv = ([path] + arguments).map { strdup($0) } + [nil]
        defer { argv.forEach { free($0) } }
        let variables = (environment ?? ProcessInfo.processInfo.environment).map { "\($0.key)=\($0.value)" }
        let envp = variables.map { strdup($0) } + [nil]
        defer { envp.forEach { free($0) } }

        var processID: pid_t = 0
        guard posix_spawn(&processID, path, &fileActions, &attributes, argv, envp) == 0 else { return nil }
        return processID
    }

    /// The raw wait status, or `nil` once the command's group was killed for taking longer than
    /// `timeout` or for a cancelled task.
    private static func waitForExit(of processID: pid_t, timeout: Duration) async -> Int32? {
        let deadline = ContinuousClock.now + timeout
        var status: Int32 = 0
        // Workaround: there is no async wait for a process without Dispatch, so this checks
        // every few milliseconds. The commands it runs last well under a second.
        while true {
            let waited = waitpid(processID, &status, WNOHANG)
            if waited == processID {
                return status
            }
            if waited == -1, errno != EINTR {
                return nil
            }
            if ContinuousClock.now >= deadline || Task.isCancelled {
                kill(-processID, SIGKILL)
                while waitpid(processID, &status, 0) == -1, errno == EINTR {}
                return nil
            }
            try? await Task.sleep(for: .milliseconds(10))
        }
    }
}
