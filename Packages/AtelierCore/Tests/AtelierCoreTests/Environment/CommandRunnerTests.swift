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
}
