@testable import AtelierCore
import Foundation
import Testing

struct ExecutableLocatorTests {
    private let locator = ExecutableLocator { path in
        ["/usr/bin/git", "/opt/homebrew/bin/claude", "/Users/me/.local/bin/claude"].contains(path)
    }

    @Test func searchesThePathInOrder() {
        let url = locator.locate("claude", searchPath: "/usr/bin:/Users/me/.local/bin:/opt/homebrew/bin")

        #expect(url?.path(percentEncoded: false) == "/Users/me/.local/bin/claude")
    }

    @Test func fallsBackToInstallDirectories() {
        let url = locator.locate("claude", searchPath: "/usr/bin:/bin", fallbackDirectories: ["/opt/homebrew/bin"])

        #expect(url?.path(percentEncoded: false) == "/opt/homebrew/bin/claude")
    }

    @Test(arguments: [String?.none, "", "::"])
    func handlesAMissingOrEmptyPath(searchPath: String?) {
        let url = locator.locate("claude", searchPath: searchPath, fallbackDirectories: ["/opt/homebrew/bin"])

        #expect(url?.path(percentEncoded: false) == "/opt/homebrew/bin/claude")
    }

    @Test func returnsNilWhenNothingMatches() {
        #expect(locator.locate("claude", searchPath: "/usr/bin", fallbackDirectories: ["/bin"]) == nil)
    }

    @Test func claudeInstallDirectoriesStartInTheHomeFolder() {
        let directories = ClaudeCodeConfiguration.installDirectories(home: URL(filePath: "/Users/me", directoryHint: .isDirectory))

        #expect(directories.first == "/Users/me/.local/bin")
        #expect(directories.contains("/opt/homebrew/bin"))
    }
}
