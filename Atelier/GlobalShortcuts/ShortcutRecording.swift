import Observation

/// Whether the user is recording a shortcut in Settings. Global hot keys reach the app before
/// any key event, so the app lets its own go meanwhile: otherwise ⌃⌥O could never be recorded,
/// it would show the overview.
@Observable
final class ShortcutRecording {
    static let shared = ShortcutRecording()

    private(set) var isActive = false

    func begin() {
        isActive = true
    }

    func end() {
        isActive = false
    }
}
