/// Where a widget's window is, seen from the Space the user is on. macOS gives no public
/// identifier for a Space, so this is all the app can know about it.
public enum SpacePresence: Sendable, Equatable {
    /// On the Space the user is looking at.
    case activeSpace
    /// On another Space, which macOS switches to when the window is activated.
    case otherSpace
    /// On every Space.
    case allSpaces
    case minimized
    /// Not on screen: no window, or a hidden app.
    case hidden

    public init(isVisible: Bool, isMiniaturized: Bool, isOnActiveSpace: Bool, joinsAllSpaces: Bool) {
        if isMiniaturized {
            self = .minimized
        } else if isVisible == false {
            self = .hidden
        } else if joinsAllSpaces {
            self = .allSpaces
        } else if isOnActiveSpace {
            self = .activeSpace
        } else {
            self = .otherSpace
        }
    }

    /// Whether the user sees the window without switching Space.
    public var isInView: Bool {
        self == .activeSpace || self == .allSpaces
    }
}
