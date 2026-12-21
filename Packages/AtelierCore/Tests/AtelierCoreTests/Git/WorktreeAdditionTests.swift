@testable import AtelierCore
import Foundation
import Testing

struct WorktreeAdditionTests {
    private let path = URL(filePath: "/Worktrees/api/feat-passkeys", directoryHint: .isDirectory)

    @Test func createsANewBranchFromTheCurrentCommit() {
        let addition = WorktreeAddition(path: path, branch: "feat/passkeys", createsBranch: true)

        #expect(addition.arguments == ["worktree", "add", "-b", "feat/passkeys", "--", "/Worktrees/api/feat-passkeys/"])
    }

    @Test func checksOutAnExistingBranch() {
        let addition = WorktreeAddition(path: path, branch: "feat/passkeys", createsBranch: false)

        #expect(addition.arguments == ["worktree", "add", "--", "/Worktrees/api/feat-passkeys/", "feat/passkeys"])
    }

    @Test func keepsSpacesInThePathAsOneArgument() {
        let addition = WorktreeAddition(
            path: URL(filePath: "/My Worktrees/api/fix", directoryHint: .isDirectory),
            branch: "fix",
            createsBranch: true
        )

        #expect(addition.arguments.last == "/My Worktrees/api/fix/")
    }
}
