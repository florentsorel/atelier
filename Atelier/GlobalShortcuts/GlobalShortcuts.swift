import AppKit
import Observation
import os

/// Registers the app's global shortcuts and keeps the ones that could not be registered, so
/// that the app shows them instead of failing silently. It tries those again when another app
/// quits and when Atelier becomes active: the user may have quit or reconfigured the app that
/// held them.
@Observable
final class GlobalShortcuts {
    /// The shortcuts that are not available, with the reason.
    private(set) var problems: [GlobalShortcut.Action: GlobalHotKeyError] = [:]

    @ObservationIgnored private var hotKeys: [GlobalShortcut.Action: GlobalHotKey] = [:]
    @ObservationIgnored private var perform: ((GlobalShortcut.Action) -> Void)?
    @ObservationIgnored private var retries: [Task<Void, Never>] = []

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
        guard self.perform == nil else { return }
        self.perform = perform
        for shortcut in AppShortcuts.global {
            register(shortcut)
        }
        retries = [
            retry(on: NSWorkspace.didTerminateApplicationNotification, from: NSWorkspace.shared.notificationCenter),
            retry(on: NSApplication.didBecomeActiveNotification, from: .default),
        ]
    }

    /// Tries again the shortcuts that could not be registered.
    func retryUnavailable() {
        for shortcut in AppShortcuts.global where problems[shortcut.action] != nil {
            register(shortcut)
        }
    }

    private func register(_ shortcut: GlobalShortcut) {
        guard let perform, hotKeys[shortcut.action] == nil else { return }
        do {
            hotKeys[shortcut.action] = try GlobalHotKey(
                keyCode: shortcut.keyCode,
                modifiers: shortcut.carbonModifiers,
                isExclusive: true,
                onPress: { perform(shortcut.action) }
            )
            if problems.removeValue(forKey: shortcut.action) != nil {
                Self.logger.info("Registered \(shortcut.symbols, privacy: .public) after it was taken")
            }
        } catch {
            if problems[shortcut.action] != error {
                problems[shortcut.action] = error
                Self.logger.error("Could not register \(shortcut.symbols, privacy: .public): \(error.appShortcutMessage, privacy: .public)")
            }
        }
    }

    private func retry(on name: Notification.Name, from center: NotificationCenter) -> Task<Void, Never> {
        Task { [weak self] in
            for await _ in center.notifications(named: name) {
                guard self?.problems.isEmpty == false else { continue }
                self?.retryUnavailable()
                // Workaround: an app that quits can still hold its hot keys for a moment after
                // the notification. One more try a second later catches it.
                guard self?.problems.isEmpty == false else { continue }
                try? await Task.sleep(for: .seconds(1))
                self?.retryUnavailable()
            }
        }
    }
}
