import AtelierCore
import Foundation
import Testing

@Suite(.tags(.process))
struct CommandRunnerTests {
    @Test func returnsWhatTheCommandPrintedAndItsStatus() async {
        let output = await CommandRunner().run(URL(filePath: "/bin/echo"), ["hello"], environment: nil)
        #expect(output?.standardOutput == "hello\n")
        #expect(output?.status == 0)
    }

    @Test func aCommandThatDoesNotFinishInTimeGivesNothing() async {
        let clock = ContinuousClock()
        let start = clock.now
        let output = await CommandRunner().run(URL(filePath: "/bin/sleep"), ["10"], environment: nil, timeout: .milliseconds(200))
        #expect(output == nil)
        #expect(clock.now - start < .seconds(5))
    }

    @Test func aMissingCommandGivesNothing() async {
        let output = await CommandRunner().run(URL(filePath: "/nonexistent/command"), [], environment: nil)
        #expect(output == nil)
    }

    @Test func aProcessLeftRunningByTheCommandDoesNotHoldItsOutput() async {
        let clock = ContinuousClock()
        let start = clock.now
        let output = await CommandRunner().run(URL(filePath: "/bin/sh"), ["-c", "echo done; sleep 5 &"], environment: nil, timeout: .seconds(3))
        #expect(output?.standardOutput == "done\n")
        #expect(clock.now - start < .seconds(2))
    }

    @Test func aTimeoutEndsWhatTheCommandStarted() async throws {
        let pidFile = URL.temporaryDirectory.appending(path: "atelier-test-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: pidFile) }
        let output = await CommandRunner().run(URL(filePath: "/bin/sh"), ["-c", "sleep 30 & echo $! > '\(pidFile.path(percentEncoded: false))'; wait"], environment: nil, timeout: .milliseconds(500))
        #expect(output == nil)
        let text = try String(contentsOf: pidFile, encoding: .utf8)
        let grandchild = try #require(pid_t(text.trimmingCharacters(in: .whitespacesAndNewlines)))
        var isGone = false
        for _ in 0..<50 where isGone == false {
            isGone = kill(grandchild, 0) == -1 && errno == ESRCH
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(isGone)
    }
}
