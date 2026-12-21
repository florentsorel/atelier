import Foundation

/// The project folders the user works on, in the order they added them. A new task picks its
/// project among them.
public struct ProjectFolders: Hashable, Sendable {
    public private(set) var folders: [URL]

    public init(_ folders: [URL] = []) {
        self.folders = []
        add(folders)
    }

    /// Adds the folders not in the list yet, at the end. The same folder written another way
    /// (a trailing slash, `..`) is the same folder.
    public mutating func add(_ newFolders: [URL]) {
        for folder in newFolders {
            let standardized = Self.standardized(folder)
            if folders.contains(where: { Self.path(of: $0) == Self.path(of: standardized) }) == false {
                folders.append(standardized)
            }
        }
    }

    public mutating func remove(_ folder: URL) {
        let path = Self.path(of: Self.standardized(folder))
        folders.removeAll { Self.path(of: $0) == path }
    }

    public var paths: [String] {
        folders.map(Self.path(of:))
    }

    /// The folders saved as paths: the app is not sandboxed, so it needs no bookmark to open
    /// them again.
    public init(paths: [String]) {
        self.init(paths.map { URL(filePath: $0, directoryHint: .isDirectory) })
    }

    /// A Git repository has a `.git` folder, or a `.git` file in a worktree.
    public static func isGitRepository(_ folder: URL, fileExists: (URL) -> Bool = { FileManager.default.fileExists(atPath: $0.path(percentEncoded: false)) }) -> Bool {
        fileExists(folder.appending(path: ".git"))
    }

    private static func standardized(_ folder: URL) -> URL {
        URL(filePath: folder.standardizedFileURL.path(percentEncoded: false), directoryHint: .isDirectory)
    }

    private static func path(of folder: URL) -> String {
        let path = folder.path(percentEncoded: false)
        return path.count > 1 && path.hasSuffix("/") ? String(path.dropLast()) : path
    }
}
