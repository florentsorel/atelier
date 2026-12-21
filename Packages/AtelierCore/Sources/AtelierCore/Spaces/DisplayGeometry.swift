import CoreGraphics

/// Where a window is, in the coordinates of the window server: origin at the top left of the
/// primary display, y going down. AppKit puts the origin at the bottom left, y going up.
public enum DisplayGeometry {
    /// An AppKit frame in window server coordinates. `primaryDisplayHeight` is the height of the
    /// display that has the menu bar, the one AppKit's frames are measured from.
    public static func windowServerRect(fromAppKit frame: CGRect, primaryDisplayHeight: CGFloat) -> CGRect {
        CGRect(x: frame.minX, y: primaryDisplayHeight - frame.maxY, width: frame.width, height: frame.height)
    }

    /// The display that holds most of `frame`, or `nil` when the frame is on none of them.
    public static func display(containing frame: CGRect, among displays: [CGRect]) -> CGRect? {
        displays
            .map { display in (display, area(display.intersection(frame))) }
            .filter { $0.1 > 0 }
            .max { $0.1 < $1.1 }?
            .0
    }

    private static func area(_ rect: CGRect) -> CGFloat {
        rect.isNull ? 0 : rect.width * rect.height
    }
}
