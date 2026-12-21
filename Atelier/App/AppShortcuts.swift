import AtelierCore
import SwiftUI

/// Every keyboard shortcut of the app, read from the user's settings, in one place. The
/// default keys and the rules they follow are in the core (`ShortcutAction.defaultKeys`,
/// `ShortcutRules`); Settings › Shortcuts changes them.
///
/// Views read these while drawing, so a change in Settings updates every menu and button.
enum AppShortcuts {
    /// Only the shortcuts that follow the rules act: a saved one that breaks them, such as one
    /// saved before a rule existed, acts with its default keys, while Settings shows its problem.
    private static var bindings: ShortcutBindings {
        ShortcutRules.applicable(AppSettings.shared.shortcuts)
    }

    /// The keys of a menu item or button, or `nil` when the user turned the shortcut off.
    static func menu(_ action: ShortcutAction) -> KeyboardShortcut? {
        bindings.keys(for: action)?.keyboardShortcut
    }

    static var newTask: KeyboardShortcut? { menu(.newTask) }
    static var launchTask: KeyboardShortcut? { menu(.launchTask) }
    static var interruptTurn: KeyboardShortcut? { menu(.interruptTurn) }
    static var stopSession: KeyboardShortcut? { menu(.stopSession) }
    static var archiveTask: KeyboardShortcut? { menu(.archiveTask) }
    static var allowPermission: KeyboardShortcut? { menu(.allowPermission) }
    static var denyPermission: KeyboardShortcut? { menu(.denyPermission) }
    static var sendMessage: KeyboardShortcut? { menu(.sendMessage) }
    static var detachAgent: KeyboardShortcut? { menu(.detachAgent) }
    static var attachAgent: KeyboardShortcut? { menu(.attachAgent) }
    static var toggleAttentionPanel: KeyboardShortcut? { menu(.toggleAttentionPanel) }

    /// Whether Bigger keeps ⌘+, which the terminal then also takes as ⌘=.
    static var biggerTerminalTextHasDefaultKeys: Bool {
        bindings.keys(for: .biggerTerminalText) == ShortcutAction.biggerTerminalText.defaultKeys
    }

    // MARK: Global shortcuts

    /// They work from any app. None of them answers a permission: that is done on screen,
    /// with the exact command in view.
    static var global: [GlobalShortcut] {
        GlobalShortcut.Action.all.compactMap(global)
    }

    static func global(_ action: GlobalShortcut.Action) -> GlobalShortcut? {
        action.keys(in: bindings).map { GlobalShortcut(action: action, keys: $0) }
    }

    /// The Voice Lab's hold-to-talk key.
    static var voiceLabHoldToTalk: KeyCombination? {
        bindings.keys(for: .voiceLabHoldToTalk)
    }
}
