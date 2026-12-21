import AppKit
import AtelierCore
import Observation

/// Listens for the next key press in the app while the user records a shortcut. Escape cancels,
/// Delete removes the shortcut, any other key with its modifiers is the new shortcut. Leaving
/// the window or the app cancels too, so that the global shortcuts do not stay let go.
@Observable
final class KeyRecorder {
    private(set) var isRecording = false
    /// The modifiers held right now, shown while recording.
    private(set) var heldModifiers: KeyModifiers = []

    @ObservationIgnored private var monitor: Any?
    @ObservationIgnored private var onKeys: ((KeyCombination) -> Void)?
    @ObservationIgnored private var onRemove: (() -> Void)?
    @ObservationIgnored private var watchers: [Task<Void, Never>] = []

    func start(onKeys: @escaping (KeyCombination) -> Void, onRemove: (() -> Void)?) {
        guard isRecording == false else { return }
        self.onKeys = onKeys
        self.onRemove = onRemove
        isRecording = true
        heldModifiers = []
        ShortcutRecording.shared.begin(self)
        watchers = [
            Task { [weak self] in
                for await _ in NotificationCenter.default.notifications(named: NSApplication.didResignActiveNotification) {
                    self?.stop()
                    return
                }
            },
        ]
        if let window = NSApp.keyWindow {
            watchers.append(Task { [weak self, weak window] in
                guard let window else { return }
                for await _ in NotificationCenter.default.notifications(named: NSWindow.didResignKeyNotification, object: window) {
                    self?.stop()
                    return
                }
            })
        }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            guard let self else { return event }
            return handle(event)
        }
    }

    func stop() {
        guard isRecording else { return }
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
        watchers.forEach { $0.cancel() }
        watchers = []
        onKeys = nil
        onRemove = nil
        isRecording = false
        heldModifiers = []
        ShortcutRecording.shared.end(self)
    }

    private func handle(_ event: NSEvent) -> NSEvent? {
        if event.type == .flagsChanged {
            heldModifiers = KeyModifiers(event.modifierFlags)
            return event
        }
        let keys = KeyCombination(event: event)
        if let keys, keys.modifiers.isEmpty, keys.key.named == .escape {
            stop()
            return nil
        }
        if let keys, keys.modifiers.isEmpty, keys.key.named == .delete || keys.key.named == .forwardDelete {
            let onRemove = onRemove
            stop()
            onRemove?()
            return nil
        }
        guard let keys else {
            NSSound.beep()
            return nil
        }
        let onKeys = onKeys
        stop()
        onKeys?(keys)
        return nil
    }
}
