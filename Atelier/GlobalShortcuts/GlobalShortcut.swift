import AtelierCore
import SwiftUI

/// A shortcut that works from any app and on any Space, registered with Carbon, and the
/// same keys as a menu item's shortcut while Atelier is in front.
struct GlobalShortcut: Identifiable {
    enum Action: Hashable {
        case nextWaitingTask
        /// A task by its number, from 1, in creation order.
        case task(number: Int)
        case overview
        case newUpcomingTask

        /// Every action, in the order the app lists them.
        static var all: [Action] {
            [.nextWaitingTask] + (1...9).map { .task(number: $0) } + [.overview, .newUpcomingTask]
        }

        /// The settings row that holds the keys.
        var slot: ShortcutSlot {
            switch self {
            case .nextWaitingTask: .action(.nextWaitingTask)
            case .task: .taskNumbers
            case .overview: .action(.overview)
            case .newUpcomingTask: .action(.newUpcomingTask)
            }
        }

        func keys(in bindings: ShortcutBindings) -> KeyCombination? {
            switch self {
            case .task(let number): bindings.keys(forTask: number)
            default:
                if case .action(let action) = slot { bindings.keys(for: action) } else { nil }
            }
        }
    }

    let action: Action
    let keys: KeyCombination

    var id: Action { action }

    /// A virtual key code: the key's place on the keyboard, whatever its layout.
    var keyCode: UInt32 { UInt32(keys.key.keyCode) }
    var carbonModifiers: UInt32 { keys.carbonModifiers }
    /// What the key types on the layout selected now, since the hot key fires on the key's
    /// place: the menu item shows the same key the hot key answers.
    var keyboardShortcut: KeyboardShortcut? { keys.keyboardShortcut(in: .global) }
    /// The keys as menus write them, such as ⌃⇥.
    var symbols: String { keys.symbols(in: .global) }
}
