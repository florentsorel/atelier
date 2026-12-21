@testable import AtelierCore
import Foundation
import Testing

@Suite(.tags(.process), .timeLimit(.minutes(1)))
struct GitClientTests {
    @Test func returnsWhatGitPrinted() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }

        let output = try await scratch.git.run(["rev-parse", "--abbrev-ref", "HEAD"], in: scratch.repository)

        #expect(output == GitOutput(status: 0, standardOutput: "main\n", standardError: ""))
    }

    @Test func checkThrowsGitsOwnMessage() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }

        await #expect(throws: GitError.failed(
            command: "git checkout no-such-branch",
            status: 1,
            message: "error: pathspec 'no-such-branch' did not match any file(s) known to git"
        )) {
            try await scratch.git.check(["checkout", "no-such-branch"], in: scratch.repository)
        }
    }

    @Test func missingExecutableFailsToLaunch() async {
        let git = GitClient(executable: URL(filePath: "/no/such/git"))

        await #expect {
            try await git.run(["status"], in: FileManager.default.temporaryDirectory)
        } throws: { error in
            guard case GitError.launchFailed(let executable, _) = error else { return false }
            return executable == "/no/such/git"
        }
    }
}
