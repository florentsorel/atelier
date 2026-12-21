import Foundation

/// Where the app puts task worktrees: one folder per project in a folder the app owns, then
/// one folder per branch, so that a path read in a terminal tells which task it belongs to.
public struct WorktreeLayout: Sendable, Equatable {
    public var root: URL

    public init(root: URL) {
        self.root = root
    }

    /// The task's folder. A branch name can hold slashes, which would make nested folders,
    /// so they become dashes. When that folder is taken, for example by an archived task
    /// on the same branch, the task's id tells the two apart.
    public func folder(
        repository: URL,
        branch: String,
        taskID: TaskID,
        isTaken: (URL) -> Bool
    ) -> URL {
        let project = root.appending(path: repository.lastPathComponent, directoryHint: .isDirectory)
        let name = branch.replacing("/", with: "-")
        let preferred = project.appending(path: name, directoryHint: .isDirectory)
        guard isTaken(preferred) else { return preferred }
        let suffix = taskID.rawValue.uuidString.prefix(8).lowercased()
        return project.appending(path: "\(name)-\(suffix)", directoryHint: .isDirectory)
    }

    /// Whether a folder lies inside the app's worktrees folder. Git reports paths with their
    /// symbolic links resolved (`/private/tmp` for `/tmp`), so both sides are resolved first.
    public func contains(_ folder: URL) -> Bool {
        let rootPath = Self.resolvedPath(root)
        let folderPath = Self.resolvedPath(folder)
        return folderPath.hasPrefix(rootPath.hasSuffix("/") ? rootPath : rootPath + "/")
    }

    private static func resolvedPath(_ url: URL) -> String {
        url.standardizedFileURL.resolvingSymlinksInPath().path(percentEncoded: false)
    }
}
