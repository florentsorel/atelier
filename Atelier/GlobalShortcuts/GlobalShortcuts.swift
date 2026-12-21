import Observation
import os

/// Registers the app's global shortcuts and keeps the ones that could not be registered, so
/// that the app shows them instead of failing silently.
@Observable
final class GlobalShortcuts {
    /// The shortcuts that are not available, with the reason.
    private(set) var problems: [GlobalShortcut.Action: GlobalHotKeyError] = [:]

    @ObservationIgnored private var hotKeys: [GlobalShortcut.Action: GlobalHotKey] = [:]

    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "GlobalShortcuts")

    /// The shortcuts that could not be registered, grouped by reason, in the order the app
    /// lists them.
    var unavailable: [(shortcuts: [GlobalShortcut], problem: GlobalHotKeyError)] {
        var groups: [(shortcuts: [GlobalShortcut], problem: GlobalHotKeyError)] = []
        for shortcut in AppShortcuts.global {
            guard let problem = problems[shortcut.action] else { continue }
            if let index = groups.firstIndex(where: { $0.problem == problem }) {
                groups[index].shortcuts.append(shortcut)
            } else {
                groups.append(([shortcut], problem))
            }
        }
        return groups
    }

    func problem(for action: GlobalShortcut.Action) -> GlobalHotKeyError? {
        problems[action]
    }

    /// Registers every shortcut of `AppShortcuts.global`, once. Each one is exclusive: a key
    /// that goes to a task must not also act in another app, and only an exclusive
    /// registration learns that another app holds the keys.
    func register(perform: @escaping (GlobalShortcut.Action) -> Void) {
        guard hotKeys.isEmpty, problems.isEmpty else { return }
        for shortcut in AppShortcuts.global {
            do {
                hotKeys[shortcut.action] = try GlobalHotKey(
                    keyCode: shortcut.keyCode,
                    modifiers: shortcut.carbonModifiers,
                    isExclusive: true,
                    onPress: { perform(shortcut.action) }
                )
            } catch {
                problems[shortcut.action] = error
                Self.logger.error("Could not register \(shortcut.symbols, privacy: .public): \(error.message, privacy: .public)")
            }
        }
    }
}
