import Foundation

/// Whether a project folder can hold tasks: a task makes its worktree from a Git repository.
public enum ProjectFolderState: Hashable, Sendable {
    case repository
    case notARepository
    /// Moved or deleted since the user added it.
    case missing

    /// A Git repository has a `.git` folder, or a `.git` file in a worktree.
    public init(of folder: URL, fileExists: (URL) -> Bool = { FileManager.default.fileExists(atPath: $0.path(percentEncoded: false)) }) {
        if fileExists(folder) == false {
            self = .missing
        } else if fileExists(folder.appending(path: ".git")) {
            self = .repository
        } else {
            self = .notARepository
        }
    }
}
