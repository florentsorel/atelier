import SwiftUI

/// Menu items that say which global shortcuts could not be registered, and why.
struct UnavailableShortcutsSection: View {
    let shortcuts: GlobalShortcuts

    var body: some View {
        let unavailable = shortcuts.unavailable
        if unavailable.isEmpty == false {
            Divider()
            Section(String(localized: "Shortcuts Not Available", comment: "Menu section listing the global shortcuts that could not be registered.")) {
                ForEach(unavailable, id: \.problem) { group in
                    Text(group.shortcuts.map(\.symbols).joined(separator: " "))
                    Text(group.problem.appShortcutMessage)
                }
            }
        }
    }
}
