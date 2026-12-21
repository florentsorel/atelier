@testable import AtelierCore
import Foundation
import Testing

struct WorktreeListingTests {
    @Test func readsEachWorktreeWithItsBranch() {
        let output = [
            "worktree /repo", "HEAD abc", "branch refs/heads/main", "",
            "worktree /app/Worktrees/repo/feat-x", "HEAD def", "branch refs/heads/feat/x", "",
            "worktree /tmp/detached", "HEAD 012", "detached", "",
        ].joined(separator: "\0")

        let listings = WorktreeListing.parse(output)

        #expect(listings == [
            WorktreeListing(path: URL(filePath: "/repo", directoryHint: .isDirectory), branch: "main"),
            WorktreeListing(path: URL(filePath: "/app/Worktrees/repo/feat-x", directoryHint: .isDirectory), branch: "feat/x"),
            WorktreeListing(path: URL(filePath: "/tmp/detached", directoryHint: .isDirectory), branch: nil),
        ])
    }

    @Test func keepsPathsWithSpacesAndNewlines() {
        let output = ["worktree /a folder/with\nnewline", "branch refs/heads/x", ""].joined(separator: "\0")

        #expect(WorktreeListing.parse(output).first?.path.path(percentEncoded: false) == "/a folder/with\nnewline/")
    }

    @Test func readsAnEmptyOutput() {
        #expect(WorktreeListing.parse("").isEmpty)
    }

    @Test(.tags(.process)) func readsGitsOwnOutput() async throws {
        let scratch = try await ScratchRepository()
        defer { scratch.remove() }
        let folder = scratch.worktrees.appending(path: "project/feat-x", directoryHint: .isDirectory)
        try await scratch.git.check(["worktree", "add", "-b", "feat/x", "--", folder.path(percentEncoded: false)], in: scratch.repository)

        let listings = WorktreeListing.parse(try await scratch.git.check(WorktreeListing.arguments, in: scratch.repository))

        #expect(listings.map(\.branch) == ["main", "feat/x"])
        #expect(listings.last?.path.standardizedFileURL == folder.standardizedFileURL)
    }
}
