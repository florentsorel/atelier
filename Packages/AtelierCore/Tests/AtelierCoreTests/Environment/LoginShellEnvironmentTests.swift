@testable import AtelierCore
import Foundation
import Testing

struct LoginShellEnvironmentTests {
    private let marker = "__ATELIER_ENVIRONMENT__"

    @Test func parsesVariablesBetweenTheMarkers() throws {
        let output = Data("Welcome back!\n\(marker)PATH=/usr/bin:/bin\0HOME=/Users/me\0\(marker)".utf8)

        let environment = try #require(LoginShellEnvironment.parse(output))

        #expect(environment == ["PATH": "/usr/bin:/bin", "HOME": "/Users/me"])
    }

    @Test func keepsEqualSignsAndNewlinesInValues() throws {
        let output = Data("\(marker)OPTIONS=a=b\0NOTE=line one\nline two\0\(marker)".utf8)

        let environment = try #require(LoginShellEnvironment.parse(output))

        #expect(environment["OPTIONS"] == "a=b")
        #expect(environment["NOTE"] == "line one\nline two")
    }

    @Test(arguments: ["", "PATH=/usr/bin", "\u{0}__ATELIER_ENVIRONMENT__PATH=/usr/bin"])
    func returnsNilWithoutBothMarkers(output: String) {
        #expect(LoginShellEnvironment.parse(Data(output.utf8)) == nil)
    }

    @Test(.tags(.process), .timeLimit(.minutes(1)))
    func readsTheEnvironmentOfARealShell() async throws {
        let environment = try #require(await LoginShellEnvironment.load(shell: URL(filePath: "/bin/zsh")))

        #expect(environment["PATH"]?.isEmpty == false)
    }

    @Test(.tags(.process))
    func returnsNilWhenTheShellCannotRun() async {
        let environment = await LoginShellEnvironment.load(shell: URL(filePath: "/nonexistent/shell"))

        #expect(environment == nil)
    }
}
