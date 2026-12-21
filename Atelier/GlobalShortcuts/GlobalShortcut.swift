import SwiftUI

/// A shortcut that works from any app and on any Space, registered with Carbon, and the
/// same keys as a menu item's shortcut while Atelier is in front.
struct GlobalShortcut: Identifiable {
    enum Action: Hashable {
        case nextWaitingTask
        /// A task by its place in the sidebar, from 1.
        case task(number: Int)
        case overview
        case newUpcomingTask
    }

    let action: Action
    /// A virtual key code: the key's place on the keyboard, whatever its layout.
    let keyCode: UInt32
    let carbonModifiers: UInt32
    let keyboardShortcut: KeyboardShortcut
    /// The keys as menus write them, such as ⌃⇥.
    let symbols: String

    var id: Action { action }
}
