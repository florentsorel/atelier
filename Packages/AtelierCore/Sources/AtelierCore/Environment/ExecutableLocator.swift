import Foundation

/// Finds a command-line tool the way a shell would, then in known install folders.
///
/// An app launched from the Finder does not get the user's shell `PATH`, so tools
/// installed in the home folder are not found without the fallback folders.
public struct ExecutableLocator: Sendable {
    private let isExecutable: @Sendable (String) -> Bool

    public init(isExecutable: @escaping @Sendable (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) }) {
        self.isExecutable = isExecutable
    }

    public func locate(_ name: String, searchPath: String?, fallbackDirectories: [String] = []) -> URL? {
        let pathDirectories = (searchPath ?? "").split(separator: ":").map(String.init)
        for directory in pathDirectories + fallbackDirectories where directory.isEmpty == false {
            let candidate = URL(filePath: directory, directoryHint: .isDirectory).appending(path: name)
            if isExecutable(candidate.path(percentEncoded: false)) {
                return candidate
            }
        }
        return nil
    }
}
