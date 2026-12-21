import Foundation

/// One worktree of a repository, as `git worktree list --porcelain -z` reports it.
public struct WorktreeListing: Sendable, Equatable {
    public var path: URL
    /// The branch checked out in it, without `refs/heads/`. Nil for a detached head.
    public var branch: String?

    public init(path: URL, branch: String?) {
        self.path = path
        self.branch = branch
    }

    public static let arguments = ["worktree", "list", "--porcelain", "-z"]

    /// Reads the output of `arguments`. Each attribute ends with a NUL, and each worktree
    /// with an empty attribute, so paths with spaces or newlines read as they are.
    public static func parse(_ output: String) -> [WorktreeListing] {
        var listings: [WorktreeListing] = []
        var current: WorktreeListing?
        for field in output.split(separator: "\0", omittingEmptySubsequences: false) {
            if field.isEmpty {
                if let current {
                    listings.append(current)
                }
                current = nil
            } else if let path = field.value(after: "worktree ") {
                current = WorktreeListing(path: URL(filePath: path, directoryHint: .isDirectory), branch: nil)
            } else if let reference = field.value(after: "branch ") {
                current?.branch = reference.value(after: "refs/heads/") ?? reference
            }
        }
        if let current {
            listings.append(current)
        }
        return listings
    }
}

private extension StringProtocol {
    func value(after prefix: String) -> String? {
        guard hasPrefix(prefix) else { return nil }
        return String(dropFirst(prefix.count))
    }
}
