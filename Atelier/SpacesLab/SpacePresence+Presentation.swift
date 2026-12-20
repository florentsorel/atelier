import AtelierCore
import Foundation

extension SpacePresence {
    var title: String {
        switch self {
        case .activeSpace: String(localized: "On This Space", comment: "Where a widget window is: on the Space the user looks at.")
        case .otherSpace: String(localized: "On Another Space", comment: "Where a widget window is: on a Space the user does not look at.")
        case .allSpaces: String(localized: "On All Spaces", comment: "Where a widget window is: on every Space.")
        case .minimized: String(localized: "Minimized", comment: "Where a widget window is: minimized in the Dock.")
        case .hidden: String(localized: "Hidden", comment: "Where a widget window is: not on screen.")
        }
    }

    var symbolName: String {
        switch self {
        case .activeSpace: "macwindow"
        case .otherSpace: "rectangle.on.rectangle"
        case .allSpaces: "pin"
        case .minimized: "dock.rectangle"
        case .hidden: "eye.slash"
        }
    }
}
