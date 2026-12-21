import Foundation

extension String {
    /// A path as a terminal writes it: the home folder as `~`, and no slash at the end of a folder.
    var abbreviatingHomeFolder: String {
        let path = count > 1 && hasSuffix("/") ? String(dropLast()) : self
        return path.replacingHomeFolder
    }

    private var replacingHomeFolder: String {
        let home = URL.homeDirectory.path(percentEncoded: false)
        let homeWithoutSlash = home.hasSuffix("/") ? String(home.dropLast()) : home
        if self == homeWithoutSlash {
            return "~"
        }
        return hasPrefix(homeWithoutSlash + "/") ? "~" + dropFirst(homeWithoutSlash.count) : self
    }
}
