import AtelierCore
import Observation

/// Who is recording a shortcut in Settings. Global hot keys reach the app before any key event,
/// so the app lets its own go meanwhile: otherwise ⌃⌥O could never be recorded, it would show
/// the overview. One recorder at a time: starting another stops the first.
@Observable
final class ShortcutRecording {
    static let shared = ShortcutRecording()

    private var ownership = RecordingOwnership<ObjectIdentifier>()
    @ObservationIgnored private weak var recorder: KeyRecorder?

    var isActive: Bool {
        ownership.isRecording
    }

    func begin(_ recorder: KeyRecorder) {
        let previous = self.recorder
        if ownership.begin(ObjectIdentifier(recorder)) != nil {
            previous?.stop()
        }
        self.recorder = recorder
    }

    /// Ends the recording only if `recorder` holds it.
    func end(_ recorder: KeyRecorder) {
        if ownership.end(ObjectIdentifier(recorder)) {
            self.recorder = nil
        }
    }
}
