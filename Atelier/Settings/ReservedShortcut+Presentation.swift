import AtelierCore
import Foundation

extension ReservedShortcut {
    var isSystem: Bool {
        scope == .global
    }

    /// What the keys do, to end the sentence “macOS uses ⌘Space to …”.
    var purpose: String {
        switch self {
        case .quit: String(localized: "quit", comment: "What ⌘Q does, ending “Every Mac app uses ⌘Q to …”.")
        case .hide: String(localized: "hide the app", comment: "What ⌘H does, ending “Every Mac app uses ⌘H to …”.")
        case .hideOthers: String(localized: "hide the other apps", comment: "What ⌥⌘H does, ending “Every Mac app uses ⌥⌘H to …”.")
        case .settings: String(localized: "open its settings", comment: "What ⌘, does, ending “Every Mac app uses ⌘, to …”.")
        case .closeWindow: String(localized: "close a window", comment: "What ⌘W does, ending “Every Mac app uses ⌘W to …”.")
        case .minimize: String(localized: "minimize a window", comment: "What ⌘M does, ending “Every Mac app uses ⌘M to …”.")
        case .undo: String(localized: "undo", comment: "What ⌘Z does, ending “Every Mac app uses ⌘Z to …”.")
        case .redo: String(localized: "redo", comment: "What ⇧⌘Z does, ending “Every Mac app uses ⇧⌘Z to …”.")
        case .cut: String(localized: "cut", comment: "What ⌘X does, ending “Every Mac app uses ⌘X to …”.")
        case .copy: String(localized: "copy", comment: "What ⌘C does, ending “Every Mac app uses ⌘C to …”.")
        case .paste: String(localized: "paste", comment: "What ⌘V does, ending “Every Mac app uses ⌘V to …”.")
        case .selectAll: String(localized: "select all", comment: "What ⌘A does, ending “Every Mac app uses ⌘A to …”.")
        case .enterFullScreen: String(localized: "enter full screen", comment: "What ⌃⌘F does, ending “Every Mac app uses ⌃⌘F to …”.")
        case .toggleSidebar: String(localized: "show or hide the sidebar", comment: "What ⌃⌘S does, ending “Every Mac app uses ⌃⌘S to …”.")
        case .nextControl: String(localized: "move to the next control", comment: "What Tab does, ending “Every Mac app uses ⇥ to …”.")
        case .previousControl: String(localized: "move to the previous control", comment: "What Shift-Tab does, ending “Every Mac app uses ⇧⇥ to …”.")
        case .switchApps: String(localized: "switch apps", comment: "What ⌘Tab does, ending “macOS uses ⌘⇥ to …”.")
        case .switchAppsBackwards: String(localized: "switch apps backwards", comment: "What ⇧⌘Tab does, ending “macOS uses ⇧⌘⇥ to …”.")
        case .switchWindows: String(localized: "switch between an app’s windows", comment: "What ⌘` does, ending “macOS uses ⌘` to …”.")
        case .spotlight: String(localized: "open Spotlight", comment: "What ⌘Space does, ending “macOS uses ⌘Space to …”.")
        case .inputSource: String(localized: "change the input source", comment: "What ⌃Space does, ending “macOS uses ⌃Space to …”.")
        case .characterViewer: String(localized: "open the emoji and symbols viewer", comment: "What ⌃⌘Space does, ending “macOS uses ⌃⌘Space to …”.")
        case .screenshot: String(localized: "take a screenshot", comment: "What ⇧⌘3 does, ending “macOS uses ⇧⌘3 to …”.")
        case .screenshotSelection: String(localized: "take a screenshot of a selection", comment: "What ⇧⌘4 does, ending “macOS uses ⇧⌘4 to …”.")
        case .screenshotTools: String(localized: "open the screenshot tools", comment: "What ⇧⌘5 does, ending “macOS uses ⇧⌘5 to …”.")
        case .missionControl: String(localized: "open Mission Control", comment: "What ⌃↑ does, ending “macOS uses ⌃↑ to …”.")
        case .appWindows: String(localized: "show the app’s windows", comment: "What ⌃↓ does, ending “macOS uses ⌃↓ to …”.")
        case .spaceLeft: String(localized: "move one Space left", comment: "What ⌃← does, ending “macOS uses ⌃← to …”.")
        case .spaceRight: String(localized: "move one Space right", comment: "What ⌃→ does, ending “macOS uses ⌃→ to …”.")
        case .forceQuit: String(localized: "force apps to quit", comment: "What ⌥⌘Esc does, ending “macOS uses ⌥⌘⎋ to …”.")
        case .lockScreen: String(localized: "lock the screen", comment: "What ⌃⌘Q does, ending “macOS uses ⌃⌘Q to …”.")
        }
    }
}
