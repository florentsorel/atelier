import Foundation

/// A `git worktree add` that checks out a task's branch in a folder of its own.
public struct WorktreeAddition: Sendable, Equatable {
    public var path: URL
    public var branch: String
    /// Whether the branch is new. A new branch starts from the commit the repository has
    /// checked out.
    public var createsBranch: Bool

    public init(path: URL, branch: String, createsBranch: Bool) {
        self.path = path
        self.branch = branch
        self.createsBranch = createsBranch
    }

    public var arguments: [String] {
        let path = path.path(percentEncoded: false)
        return createsBranch
            ? ["worktree", "add", "-b", branch, "--", path]
            : ["worktree", "add", "--", path, branch]
    }
}
