import Carbon.HIToolbox
import os

/// A system-wide shortcut that reports its press and its release, whichever app is in front and on
/// any Space. Carbon's hot keys are the only public API that does this without the Accessibility
/// permission.
final class GlobalHotKey {
    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    private let identifier: UInt32
    private let onPress: () -> Void
    private let onRelease: () -> Void

    private static var nextIdentifier: UInt32 = 1
    /// "Atlr", so that the handler only answers the app's own hot keys.
    private static let signature: OSType = 0x41_74_6C_72

    /// An exclusive hot key fails when another app holds the same keys, and then keeps them from
    /// other apps. Without it, every app that registers the keys is called.
    init(
        keyCode: UInt32,
        modifiers: UInt32,
        isExclusive: Bool = false,
        onPress: @escaping () -> Void,
        onRelease: @escaping () -> Void = {}
    ) throws(GlobalHotKeyError) {
        identifier = Self.nextIdentifier
        Self.nextIdentifier += 1
        self.onPress = onPress
        self.onRelease = onRelease

        var eventTypes = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased)),
        ]
        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            globalHotKeyHandler,
            eventTypes.count,
            &eventTypes,
            Unmanaged.passUnretained(self).toOpaque(),
            &handlerRef
        )
        guard installStatus == noErr else {
            throw .registrationFailed(status: installStatus)
        }

        let hotKeyID = EventHotKeyID(signature: Self.signature, id: identifier)
        let registerStatus = RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            isExclusive ? OptionBits(kEventHotKeyExclusive) : 0,
            &hotKeyRef
        )
        guard registerStatus == noErr else {
            unregister()
            throw registerStatus == OSStatus(eventHotKeyExistsErr) ? .alreadyTaken : .registrationFailed(status: registerStatus)
        }
    }

    /// The event handler holds an unretained reference to the hot key, so it goes with it.
    isolated deinit {
        unregister()
    }

    func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        if let handlerRef {
            RemoveEventHandler(handlerRef)
            self.handlerRef = nil
        }
    }

    fileprivate func handle(kind: UInt32, hotKeyID: EventHotKeyID) -> Bool {
        guard hotKeyID.signature == Self.signature, hotKeyID.id == identifier else { return false }
        switch Int(kind) {
        case kEventHotKeyPressed: onPress()
        case kEventHotKeyReleased: onRelease()
        default: return false
        }
        return true
    }
}

nonisolated private func globalHotKeyHandler(_ next: EventHandlerCallRef?, _ event: EventRef?, _ userData: UnsafeMutableRawPointer?) -> OSStatus {
    guard let event, let userData else { return OSStatus(eventNotHandledErr) }
    var hotKeyID = EventHotKeyID()
    let status = GetEventParameter(
        event,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &hotKeyID
    )
    guard status == noErr else { return status }
    let kind = GetEventKind(event)
    let address = Int(bitPattern: userData)
    // Carbon calls application event handlers on the main thread, from the main run loop.
    let handled = MainActor.assumeIsolated {
        guard let pointer = UnsafeMutableRawPointer(bitPattern: address) else { return false }
        return Unmanaged<GlobalHotKey>.fromOpaque(pointer).takeUnretainedValue().handle(kind: kind, hotKeyID: hotKeyID)
    }
    return handled ? noErr : OSStatus(eventNotHandledErr)
}
