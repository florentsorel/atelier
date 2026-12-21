import AtelierCore
import Foundation
import Testing

@Suite(.tags(.process))
struct TerminalProcessTests {
    @Test func theShellRunsInItsFolderWithItsEnvironment() async throws {
        let folder = try ScratchFolder()
        let process = TerminalProcess()
        let output = try await process.start(shell("pwd; echo \"$GREETING\"", environment: ["GREETING": "bonjour"], in: folder.url), size: .standard)
        let recorder = OutputRecorder(output)

        #expect(await recorder.waitFor("bonjour"))
        #expect(await recorder.text.contains(folder.url.lastPathComponent))
        #expect(await process.waitForEnding() == .exited(status: 0))
    }

    @Test func theEndingCarriesTheExitStatus() async throws {
        let process = TerminalProcess()
        _ = try await process.start(shell("exit 3"), size: .standard)

        #expect(await process.waitForEnding() == .exited(status: 3))
    }

    @Test func theOutputEndsWithTheShell() async throws {
        let process = TerminalProcess()
        let output = try await process.start(shell("echo done"), size: .standard)
        var text = ""

        for await chunk in output {
            text += String(decoding: chunk, as: UTF8.self)
        }

        #expect(text.contains("done"))
    }

    @Test func whatTheUserTypesReachesTheProgram() async throws {
        let process = TerminalProcess()
        let recorder = OutputRecorder(try await process.start(shell("read line; echo \"got $line\""), size: .standard))

        await process.write(Array("hello\n".utf8))

        #expect(await recorder.waitFor("got hello"))
        _ = await process.terminate()
    }

    @Test func theProgramReadsTheTerminalSize() async throws {
        let process = TerminalProcess()
        let recorder = OutputRecorder(try await process.start(shell("stty size"), size: TerminalSize(columns: 100, rows: 30)))

        #expect(await recorder.waitFor("30 100"))
    }

    @Test func aResizeReachesTheProgram() async throws {
        let process = TerminalProcess()
        let recorder = OutputRecorder(try await process.start(shell("read x; stty size"), size: .standard))

        await process.resize(TerminalSize(columns: 120, rows: 40))
        await process.write(Array("\n".utf8))

        #expect(await recorder.waitFor("40 120"))
        _ = await process.terminate()
    }

    /// zsh, unlike bash, does not take a controlling terminal by itself: the terminal must
    /// already be its session's.
    @Test func theTerminalControlsTheShellsSession() async throws {
        let process = TerminalProcess()
        let launch = TerminalLaunch(
            executable: URL(filePath: "/bin/zsh"),
            argumentZero: "zsh",
            arguments: ["-f", "-c", ": > /dev/tty && echo controlling"],
            environment: ["PATH": "/usr/bin:/bin"],
            directory: .temporaryDirectory
        )
        let recorder = OutputRecorder(try await process.start(launch, size: .standard))

        #expect(await recorder.waitFor("controlling"))
        _ = await process.terminate()
    }

    @Test func controlCStopsTheCommandInFront() async throws {
        let process = TerminalProcess()
        let recorder = OutputRecorder(try await process.start(interactiveShell(), size: .standard))
        #expect(await recorder.waitFor("ready$ "))
        await process.write(Array("sleep 30; echo after\n".utf8))
        #expect(await waitForJob(of: process) != nil)

        await process.write([0x03])

        #expect(await waitForNoJob(of: process))
        _ = await process.terminate()
    }

    @Test func aTerminalEndedBeforeItsShellStartsStartsNone() async {
        let process = TerminalProcess()

        #expect(await process.terminate() == nil)

        await #expect(throws: TerminalProcessError.endedBeforeStart) {
            _ = try await process.start(shell("echo started"), size: .standard)
        }
    }

    @Test func outputWaitsForItsReaderInsteadOfPilingUp() async throws {
        let process = TerminalProcess()
        let output = try await process.start(shell("head -c 20000000 /dev/zero"), size: .standard)

        try await Task.sleep(for: .seconds(1))
        var iterator = output.makeAsyncIterator()
        let first = await iterator.next()

        #expect((first?.count ?? 0) <= 512 * 1024)
        _ = await process.terminate(grace: .milliseconds(200))
    }

    @Test func aCommandInTheBackgroundIsAJob() async throws {
        let process = TerminalProcess()
        let recorder = OutputRecorder(try await process.start(interactiveShell(), size: .standard))
        #expect(await recorder.waitFor("ready$ "))

        await process.write(Array("sleep 30 &\n".utf8))
        let jobs = await waitForJobs(of: process)

        #expect(jobs.map(\.name) == ["sleep"])
        #expect(jobs.first?.isInFront == false)
        #expect(await process.foregroundJob() == nil)
        _ = await process.terminate(grace: .seconds(2))
        let group = try #require(jobs.first?.processGroup)
        #expect(await isGone(group))
    }

    @Test func aCommandInFrontOfTheShellIsAForegroundJob() async throws {
        let process = TerminalProcess()
        let recorder = OutputRecorder(try await process.start(interactiveShell(), size: .standard))
        #expect(await recorder.waitFor("ready$ "))
        #expect(await process.foregroundJob() == nil)

        await process.write(Array("sleep 30\n".utf8))
        let job = await waitForJob(of: process)

        #expect(job?.name == "sleep")
        _ = await process.terminate(grace: .seconds(2))
        let group = try #require(job?.processGroup)
        #expect(await isGone(group))
    }

    @Test func endingTheTerminalEndsTheShellAndItsCommand() async throws {
        let process = TerminalProcess()
        let recorder = OutputRecorder(try await process.start(shell("sleep 30 & echo started; wait"), size: .standard))
        #expect(await recorder.waitFor("started"))

        let ending = await process.terminate(grace: .seconds(2))

        #expect(ending == .signaled(SIGHUP))
        #expect(await process.foregroundJob() == nil)
    }

    @Test func whatIgnoresTheHangupIsKilledAfterTheGrace() async throws {
        let process = TerminalProcess()
        let recorder = OutputRecorder(try await process.start(shell("trap '' HUP; echo started; sleep 30"), size: .standard))
        #expect(await recorder.waitFor("started"))
        let clock = ContinuousClock()
        let start = clock.now

        let ending = await process.terminate(grace: .milliseconds(300))

        #expect(ending == .signaled(SIGKILL))
        #expect(clock.now - start < .seconds(3))
    }

    @Test func endingAShellThatAlreadyEndedGivesItsEnding() async throws {
        let process = TerminalProcess()
        _ = try await process.start(shell("exit 0"), size: .standard)
        _ = await process.waitForEnding()

        #expect(await process.terminate() == .exited(status: 0))
    }

    @Test func aMissingFolderIsReported() async {
        let process = TerminalProcess()
        let missing = URL(filePath: "/nonexistent/atelier-\(UUID().uuidString)", directoryHint: .isDirectory)

        await #expect(throws: TerminalProcessError.self) {
            _ = try await process.start(shell("true", in: missing), size: .standard)
        }
        #expect(await process.waitForEnding() == nil)
    }

    @Test func aProcessStartsOneShell() async throws {
        let process = TerminalProcess()
        _ = try await process.start(shell("true"), size: .standard)

        await #expect(throws: TerminalProcessError.alreadyStarted) {
            _ = try await process.start(shell("true"), size: .standard)
        }
    }

    // MARK: Helpers

    private func shell(_ script: String, environment: [String: String] = [:], in folder: URL = .temporaryDirectory) -> TerminalLaunch {
        TerminalLaunch(
            executable: URL(filePath: "/bin/sh"),
            argumentZero: "sh",
            arguments: ["-c", script],
            environment: environment.merging(["PATH": "/usr/bin:/bin"]) { own, _ in own },
            directory: folder
        )
    }

    /// An interactive shell has job control: a command it runs gets a process group of its own.
    private func interactiveShell() -> TerminalLaunch {
        TerminalLaunch(
            executable: URL(filePath: "/bin/sh"),
            argumentZero: "sh",
            arguments: ["-i"],
            environment: ["PATH": "/usr/bin:/bin", "PS1": "ready$ ", "ENV": "/dev/null"],
            directory: .temporaryDirectory
        )
    }

    private func waitForJob(of process: TerminalProcess) async -> TerminalJob? {
        let deadline = ContinuousClock.now + .seconds(5)
        while ContinuousClock.now < deadline {
            if let job = await process.foregroundJob() {
                return job
            }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return nil
    }

    private func waitForJobs(of process: TerminalProcess) async -> [TerminalJob] {
        let deadline = ContinuousClock.now + .seconds(5)
        while ContinuousClock.now < deadline {
            let jobs = await process.jobs()
            if jobs.isEmpty == false {
                return jobs
            }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return []
    }

    private func waitForNoJob(of process: TerminalProcess) async -> Bool {
        for _ in 0..<100 {
            if await process.foregroundJob() == nil {
                return true
            }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return false
    }

    private func isGone(_ group: pid_t) async -> Bool {
        let deadline = ContinuousClock.now + .seconds(3)
        while ContinuousClock.now < deadline {
            if kill(-group, 0) == -1, errno == ESRCH {
                return true
            }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return false
    }
}

/// Keeps what a terminal printed, so that a test can wait for a piece of it.
private actor OutputRecorder {
    private(set) var text = ""

    init(_ output: TerminalOutput) {
        Task { [weak self] in
            for await chunk in output {
                await self?.append(chunk)
            }
        }
    }

    func waitFor(_ expected: String, timeout: Duration = .seconds(5)) async -> Bool {
        let deadline = ContinuousClock.now + timeout
        while text.contains(expected) == false {
            guard ContinuousClock.now < deadline else { return false }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return true
    }

    private func append(_ chunk: [UInt8]) {
        text += String(decoding: chunk, as: UTF8.self)
    }
}

/// A folder of its own for one test, removed at the end.
private struct ScratchFolder: ~Copyable {
    let url: URL

    init() throws {
        url = URL.temporaryDirectory.appending(path: "atelier-terminal-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }
}
