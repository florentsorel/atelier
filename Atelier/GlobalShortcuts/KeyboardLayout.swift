import Carbon.HIToolbox
import Foundation
import Observation

/// What the keys type on the keyboard layout the user has selected now. Views that show it
/// are drawn again when the user selects another input source.
@Observable
final class KeyboardLayout {
    static let shared = KeyboardLayout()

    private var changeCount = 0
    @ObservationIgnored private var watcher: Task<Void, Never>?

    private init() {
        let name = Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String)
        watcher = Task { [weak self] in
            for await _ in DistributedNotificationCenter.default().notifications(named: name) {
                self?.changeCount += 1
            }
        }
    }

    /// The character the key at `keyCode` shows with no modifier, lowercased, or `nil` when the
    /// layout has none for it.
    func character(forKeyCode keyCode: UInt16) -> String? {
        _ = changeCount
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
        else { return nil }
        let layoutData = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue()
        guard let bytes = CFDataGetBytePtr(layoutData) else { return nil }
        let layout = UnsafeRawPointer(bytes).assumingMemoryBound(to: UCKeyboardLayout.self)
        var deadKeyState: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 4)
        let status = UCKeyTranslate(
            layout,
            keyCode,
            UInt16(kUCKeyActionDisplay),
            0,
            UInt32(LMGetKbdType()),
            OptionBits(kUCKeyTranslateNoDeadKeysMask),
            &deadKeyState,
            characters.count,
            &length,
            &characters
        )
        guard status == noErr, length > 0 else { return nil }
        let character = String(utf16CodeUnits: characters, count: length)
        guard let scalar = character.unicodeScalars.first, CharacterSet.controlCharacters.contains(scalar) == false else { return nil }
        return character.lowercased()
    }
}
