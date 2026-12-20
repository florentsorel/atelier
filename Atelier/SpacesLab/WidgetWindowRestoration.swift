import AppKit

/// Rebuilds a widget window when macOS restores the app's windows at launch. macOS restores the
/// frame but puts every window on the active Space, not on the Space it was on.
final class WidgetWindowRestoration: NSObject, NSWindowRestoration {
    static func restoreWindow(
        withIdentifier identifier: NSUserInterfaceItemIdentifier,
        state: NSCoder,
        completionHandler: @escaping (NSWindow?, (any Error)?) -> Void
    ) {
        if let window = SpacesLab.shared.windowToRestore(identifier: identifier) {
            completionHandler(window, nil)
        } else {
            completionHandler(nil, CocoaError(.featureUnsupported))
        }
    }
}
