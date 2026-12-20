import CoreGraphics

/// Tells whether the active Space is another app's full-screen Space. macOS has no public API for
/// this, so it is inferred: a regular window that covers a whole display, menu bar area included,
/// is a full-screen window. A window can cover that area only in full screen, unless the user hides
/// the menu bar and fills the screen with a window; that case reads as full screen too.
public enum FullScreenSpaceDetector {
    public static func isFullScreenSpace(
        windows: [OnScreenWindow],
        displays: [CGRect],
        excludingProcessID ownProcessID: Int32
    ) -> Bool {
        windows.contains { window in
            window.layer == 0
                && window.ownerProcessID != ownProcessID
                && displays.contains { covers(window.bounds, $0) }
        }
    }

    private static func covers(_ bounds: CGRect, _ display: CGRect) -> Bool {
        bounds.insetBy(dx: -1, dy: -1).contains(display)
    }
}
