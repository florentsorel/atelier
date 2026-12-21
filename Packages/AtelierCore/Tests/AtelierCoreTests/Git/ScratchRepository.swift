@testable import AtelierCore
import Foundation

/// A Git repository with one commit on `main`, in a temporary folder of its own, next to a
/// folder for worktrees.
struct ScratchRepository {
    let folder: URL
    let repository: URL
    let worktrees: URL
    let git = GitClient(executable: URL(filePath: "/usr/bin/git"))

    init() async throws {
        folder = FileManager.default.temporaryDirectory
            .appending(path: "atelier-tests-\(UUID().uuidString)", directoryHint: .isDirectory)
            .resolvingSymlinksInPath()
        repository = folder.appending(path: "project", directoryHint: .isDirectory)
        worktrees = folder.appending(path: "Worktrees", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: repository, withIntermediateDirectories: true)
        try await git.check(["init", "--quiet", "--initial-branch", "main"], in: repository)
        try await commit("First commit")
    }

    func commit(_ message: String) async throws {
        try await git.check([
            "-c", "user.name=Atelier Tests", "-c", "user.email=tests@atelier.invalid", "-c", "commit.gpgsign=false",
            "commit", "--quiet", "--allow-empty", "--message", message,
        ], in: repository)
    }

    func branches() async throws -> [String] {
        try await git.check(["branch", "--format", "%(refname:short)"], in: repository)
            .split(separator: "\n")
            .map(String.init)
    }

    func currentBranch(in worktree: URL) async throws -> String {
        try await git.check(["branch", "--show-current"], in: worktree)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func remove() {
        try? FileManager.default.removeItem(at: folder)
    }
}
