/// Keys that macOS or the standard menus of every Mac app already use, with their default
/// settings. A shortcut of Atelier on these keys would either never fire or take them away.
public enum ReservedShortcut: CaseIterable, Hashable, Sendable {
    case quit
    case hide
    case hideOthers
    case settings
    case closeWindow
    case minimize
    case undo
    case redo
    case cut
    case copy
    case paste
    case selectAll
    case enterFullScreen
    case toggleSidebar
    case nextControl
    case previousControl
    case switchApps
    case switchAppsBackwards
    case switchWindows
    case spotlight
    case inputSource
    case characterViewer
    case screenshot
    case screenshotSelection
    case screenshotTools
    case missionControl
    case appWindows
    case spaceLeft
    case spaceRight
    case forceQuit
    case lockScreen

    public var keys: KeyCombination {
        switch self {
        case .quit: KeyCombination(.character("q", keyCode: 12), .command)
        case .hide: KeyCombination(.character("h", keyCode: 4), .command)
        case .hideOthers: KeyCombination(.character("h", keyCode: 4), [.option, .command])
        case .settings: KeyCombination(.character(",", keyCode: 43), .command)
        case .closeWindow: KeyCombination(.character("w", keyCode: 13), .command)
        case .minimize: KeyCombination(.character("m", keyCode: 46), .command)
        case .undo: KeyCombination(.character("z", keyCode: 6), .command)
        case .redo: KeyCombination(.character("z", keyCode: 6), [.shift, .command])
        case .cut: KeyCombination(.character("x", keyCode: 7), .command)
        case .copy: KeyCombination(.character("c", keyCode: 8), .command)
        case .paste: KeyCombination(.character("v", keyCode: 9), .command)
        case .selectAll: KeyCombination(.character("a", keyCode: 0), .command)
        case .enterFullScreen: KeyCombination(.character("f", keyCode: 3), [.control, .command])
        case .toggleSidebar: KeyCombination(.character("s", keyCode: 1), [.control, .command])
        case .nextControl: KeyCombination(.tab, [])
        case .previousControl: KeyCombination(.tab, .shift)
        case .switchApps: KeyCombination(.tab, .command)
        case .switchAppsBackwards: KeyCombination(.tab, [.shift, .command])
        case .switchWindows: KeyCombination(.character("`", keyCode: 50), .command)
        case .spotlight: KeyCombination(.space, .command)
        case .inputSource: KeyCombination(.space, .control)
        case .characterViewer: KeyCombination(.space, [.control, .command])
        case .screenshot: KeyCombination(.character("3", keyCode: 20), [.shift, .command])
        case .screenshotSelection: KeyCombination(.character("4", keyCode: 21), [.shift, .command])
        case .screenshotTools: KeyCombination(.character("5", keyCode: 23), [.shift, .command])
        case .missionControl: KeyCombination(.upArrow, .control)
        case .appWindows: KeyCombination(.downArrow, .control)
        case .spaceLeft: KeyCombination(.leftArrow, .control)
        case .spaceRight: KeyCombination(.rightArrow, .control)
        case .forceQuit: KeyCombination(.escape, [.option, .command])
        case .lockScreen: KeyCombination(.character("q", keyCode: 12), [.control, .command])
        }
    }

    /// The standard menu items match the character, like any menu. The system's own shortcuts
    /// are hot keys: they match the key's place.
    public var scope: ShortcutScope {
        switch self {
        case .quit, .hide, .hideOthers, .settings, .closeWindow, .minimize, .undo, .redo, .cut,
             .copy, .paste, .selectAll, .enterFullScreen, .toggleSidebar, .nextControl, .previousControl:
            .menu
        default:
            .global
        }
    }

    public static func reserving(_ keys: KeyCombination, scope: ShortcutScope) -> ReservedShortcut? {
        allCases.first { KeyCombination.collide($0.keys, $0.scope, keys, scope) }
    }
}
