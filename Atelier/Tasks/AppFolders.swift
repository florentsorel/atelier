import Foundation

/// The folders the app owns.
enum AppFolders {
    /// `~/Library/Application Support/local.atelier.Atelier`. The `AtelierDataFolder` default
    /// moves it, so that a check of the app can run on scratch data
    /// (`-AtelierDataFolder /tmp/scratch` on the command line).
    static var data: URL {
        if let path = UserDefaults.standard.string(forKey: "AtelierDataFolder"), path.isEmpty == false {
            return URL(filePath: path, directoryHint: .isDirectory)
        }
        return URL.applicationSupportDirectory.appending(path: "local.atelier.Atelier", directoryHint: .isDirectory)
    }

    static var store: URL {
        data.appending(path: "Atelier.sqlite", directoryHint: .notDirectory)
    }

    /// Where task worktrees go, one folder per project.
    static var worktrees: URL {
        data.appending(path: "Worktrees", directoryHint: .isDirectory)
    }
}
