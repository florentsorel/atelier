import Darwin
import Foundation

/// One shell in a pseudo-terminal of its own: it starts the shell, carries the bytes both
/// ways, tells the shell its size, and ends it with everything it runs.
///
/// The shell leads a session whose controlling terminal is the pseudo-terminal, as in Terminal,
/// so that job control, Control-C and hangup behave as the user expects.
public actor TerminalProcess {
    private var shellID: pid_t = 0
    /// The primary side of the pseudo-terminal, where the app writes the user's input. -1 once
    /// closed.
    private var primary: Int32 = -1
    /// Reads the shell's output from its own copy of the primary side, so that it can finish
    /// reading while the actor closes its own.
    private var reader: FileHandle?
    private var output: AsyncStream<[UInt8]>.Continuation?
    /// Input the pseudo-terminal could not take yet, because the program in front does not read.
    private var pendingInput: [UInt8] = []
    private var isFlushScheduled = false
    private var watcher: Task<TerminalEnding, Never>?
    private var ending: TerminalEnding?

    /// How often the actor checks whether the shell is still alive.
    private static let exitPollInterval = Duration.milliseconds(200)
    private static let readSize = 64 * 1024

    public init() {}

    /// Starts the shell and returns its output, as it arrives. The stream ends once the shell
    /// has ended and its terminal is closed.
    public func start(_ launch: TerminalLaunch, size: TerminalSize) throws(TerminalProcessError) -> AsyncStream<[UInt8]> {
        guard watcher == nil else { throw .alreadyStarted }
        let shellPath = launch.executable.path(percentEncoded: false)
        let directory = launch.directory.path(percentEncoded: false)
        // The child can no longer report a failure once forked, so what can fail is checked
        // first.
        for (path, mode) in [(directory, X_OK), (shellPath, X_OK)] where access(path, mode) != 0 {
            throw .cannotStart(shell: shellPath, directory: directory, code: errno)
        }
        let started = Self.forkShell(launch, size: size)
        guard let shellID = started.processID, let primary = started.primary else {
            throw .noPseudoTerminal(code: started.code)
        }
        // Writes must not block the actor while the program in front does not read its input.
        _ = fcntl(primary, F_SETFL, fcntl(primary, F_GETFL) | O_NONBLOCK)

        self.primary = primary
        self.shellID = shellID
        let stream = startReading(primary)
        watcher = Task {
            let ending = await Self.waitForExit(of: shellID)
            shellDidEnd(ending)
            return ending
        }
        return stream
    }

    /// Sends what the user typed or pasted to the program in front.
    public func write(_ bytes: [UInt8]) {
        guard primary >= 0, bytes.isEmpty == false else { return }
        pendingInput += bytes
        flush()
    }

    /// Tells the programs in the terminal its new size. The program in front gets `SIGWINCH`.
    public func resize(_ size: TerminalSize) {
        guard primary >= 0 else { return }
        Self.setSize(size, of: primary)
    }

    /// The command that runs in front of the shell, if any. A shell waiting at its prompt is in
    /// front of its own terminal.
    public func foregroundJob() -> ForegroundJob? {
        guard primary >= 0, ending == nil else { return nil }
        let group = tcgetpgrp(primary)
        guard group > 0, group != shellID else { return nil }
        return ForegroundJob(processGroup: group, name: Self.processName(group))
    }

    /// How the shell ended, once it has. `nil` if it never started.
    public func waitForEnding() async -> TerminalEnding? {
        await watcher?.value
    }

    /// Ends the shell and what it runs, and returns how it ended. `nil` if it never started.
    ///
    /// The shell and the command in front first get `SIGHUP`, as when a terminal window closes:
    /// a shell passes it on to its jobs, and programs that save their state on hangup get to do
    /// so. Whatever still runs after `grace` is killed.
    public func terminate(grace: Duration = .seconds(2)) async -> TerminalEnding? {
        guard let watcher else { return nil }
        if let ending {
            return ending
        }
        let family = ProcessTree.descendants(of: shellID)
        let job = foregroundJob()
        for group in [job?.processGroup, shellID].compactMap(\.self) {
            kill(-group, SIGHUP)
            // A stopped job only acts on the hangup once it runs again.
            kill(-group, SIGCONT)
        }
        let deadline = ContinuousClock.now + grace
        while ending == nil, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(20))
        }
        if ending == nil {
            for group in [job?.processGroup, shellID].compactMap(\.self) {
                kill(-group, SIGKILL)
            }
            for process in family {
                kill(process, SIGKILL)
            }
            kill(shellID, SIGKILL)
        }
        return await watcher.value
    }

    deinit {
        reader?.readabilityHandler = nil
        output?.finish()
        if primary >= 0 {
            close(primary)
        }
    }

    // MARK: Private

    private func startReading(_ primary: Int32) -> AsyncStream<[UInt8]> {
        let (stream, continuation) = AsyncStream.makeStream(of: [UInt8].self)
        output = continuation
        let handle = FileHandle(fileDescriptor: dup(primary), closeOnDealloc: true)
        // `availableData` raises an exception on the error a pseudo-terminal returns once its
        // shell is gone (EIO), so the handler reads the descriptor itself.
        handle.readabilityHandler = { handle in
            var buffer = [UInt8](repeating: 0, count: Self.readSize)
            let count = buffer.withUnsafeMutableBytes { read(handle.fileDescriptor, $0.baseAddress, $0.count) }
            if count > 0 {
                continuation.yield(Array(buffer.prefix(count)))
            } else if count == 0 || (errno != EAGAIN && errno != EINTR) {
                handle.readabilityHandler = nil
                continuation.finish()
            }
        }
        reader = handle
        return stream
    }

    private func shellDidEnd(_ ending: TerminalEnding) {
        self.ending = ending
        reader?.readabilityHandler = nil
        reader = nil
        output?.finish()
        output = nil
        pendingInput.removeAll()
        if primary >= 0 {
            close(primary)
            primary = -1
        }
    }

    private func flush() {
        while pendingInput.isEmpty == false, primary >= 0 {
            let written = pendingInput.withUnsafeBytes { Darwin.write(primary, $0.baseAddress, $0.count) }
            if written > 0 {
                pendingInput.removeFirst(written)
            } else if written < 0, errno == EINTR {
                continue
            } else if written < 0, errno == EAGAIN {
                scheduleFlush()
                return
            } else {
                pendingInput.removeAll()
            }
        }
    }

    private func scheduleFlush() {
        guard isFlushScheduled == false else { return }
        isFlushScheduled = true
        Task {
            try? await Task.sleep(for: .milliseconds(10))
            isFlushScheduled = false
            flush()
        }
    }

    /// Workaround: `posix_spawn` cannot give the shell its controlling terminal. It opens the
    /// terminal before it starts the new session, and macOS only makes a terminal controlling
    /// when the session leader asks for it (`TIOCSCTTY`), which `forkpty` does in the child.
    /// Between the fork and the exec the child is a copy of one thread of a threaded app, so it
    /// only makes async-signal-safe calls with what was prepared before the fork. It can go
    /// once `posix_spawn` offers a way to set the controlling terminal.
    private static func forkShell(_ launch: TerminalLaunch, size: TerminalSize) -> (processID: pid_t?, primary: Int32?, code: Int32) {
        let argv = ([launch.argumentZero] + launch.arguments).map { strdup($0) } + [nil]
        defer { argv.forEach { free($0) } }
        let envp = launch.environment.map { strdup("\($0.key)=\($0.value)") } + [nil]
        defer { envp.forEach { free($0) } }
        guard let executable = strdup(launch.executable.path(percentEncoded: false)),
              let directory = strdup(launch.directory.path(percentEncoded: false)) else {
            return (nil, nil, ENOMEM)
        }
        defer {
            free(executable)
            free(directory)
        }
        // The app ignores some signals, such as SIGPIPE, and a child inherits that: the shell
        // gets every signal back to its default, and none blocked.
        var defaultAction = sigaction()
        defaultAction.__sigaction_u.__sa_handler = SIG_DFL
        sigemptyset(&defaultAction.sa_mask)
        var noSignal = sigset_t()
        sigemptyset(&noSignal)
        let descriptorLimit = getdtablesize()
        let clamped = size.clamped
        var window = winsize(ws_row: UInt16(clamped.rows), ws_col: UInt16(clamped.columns), ws_xpixel: 0, ws_ypixel: 0)

        var primary: Int32 = -1
        let processID = forkpty(&primary, nil, nil, &window)
        if processID < 0 {
            return (nil, nil, errno)
        }
        if processID == 0 {
            var signal: Int32 = 1
            while signal < NSIG {
                if signal != SIGKILL, signal != SIGSTOP {
                    _ = sigaction(signal, &defaultAction, nil)
                }
                signal += 1
            }
            _ = sigprocmask(SIG_SETMASK, &noSignal, nil)
            // Nothing the app has open reaches the shell.
            var descriptor: Int32 = STDERR_FILENO + 1
            while descriptor < descriptorLimit {
                _ = close(descriptor)
                descriptor += 1
            }
            guard chdir(directory) == 0 else { _exit(126) }
            _ = execve(executable, argv, envp)
            _exit(127)
        }
        _ = fcntl(primary, F_SETFD, FD_CLOEXEC)
        return (processID, primary, 0)
    }

    /// Workaround: there is no async wait for a process without Dispatch, so this checks every
    /// `exitPollInterval`. A shell lives as long as its terminal, so the check is rare.
    @concurrent
    private static func waitForExit(of processID: pid_t) async -> TerminalEnding {
        var status: Int32 = 0
        while true {
            let waited = waitpid(processID, &status, WNOHANG)
            if waited == processID {
                return TerminalEnding(waitStatus: status)
            }
            if waited == -1, errno != EINTR {
                return .lost
            }
            try? await Task.sleep(for: exitPollInterval)
        }
    }

    private static func setSize(_ size: TerminalSize, of descriptor: Int32) {
        let size = size.clamped
        var window = winsize(ws_row: UInt16(size.rows), ws_col: UInt16(size.columns), ws_xpixel: 0, ws_ypixel: 0)
        _ = ioctl(descriptor, TIOCSWINSZ, &window)
    }

    private static func processName(_ processID: pid_t) -> String? {
        var buffer = [CChar](repeating: 0, count: 256)
        let length = proc_name(processID, &buffer, UInt32(buffer.count))
        guard length > 0 else { return nil }
        return String(decoding: buffer.prefix(Int(length)).map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }
}
