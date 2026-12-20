import CoreGraphics

/// Places window frames on screens, as pure geometry. It works on any rectangles, so it does not
/// depend on `NSWindow` or `NSScreen`; the app passes in the screens' visible frames.
public enum WindowFrameFitter {
    /// The offset between a window and the one it cascades from, as AppKit does.
    public static let cascadeOffset: CGFloat = 24

    /// Moves and, if needed, shrinks `frame` so that it lies inside one of `visibleFrames`: the one
    /// it overlaps most, or the first one when it overlaps none (a screen that was unplugged).
    /// Returns `frame` unchanged when there is no screen.
    public static func fit(_ frame: CGRect, into visibleFrames: [CGRect]) -> CGRect {
        guard let screen = bestScreen(for: frame, among: visibleFrames) else { return frame }
        let width = min(frame.width, screen.width)
        let height = min(frame.height, screen.height)
        let x = min(max(frame.minX, screen.minX), screen.maxX - width)
        let y = min(max(frame.minY, screen.minY), screen.maxY - height)
        return CGRect(x: x, y: y, width: width, height: height)
    }

    /// A frame of `size` for a window opened from `anchor`, shifted down and to the right once per
    /// `step`, then fitted to the screen. In screen coordinates, y grows upward, as on macOS.
    public static func cascade(size: CGSize, from anchor: CGRect, step: Int, in visibleFrames: [CGRect]) -> CGRect {
        let offset = cascadeOffset * CGFloat(max(step, 1))
        let frame = CGRect(
            x: anchor.minX + offset,
            y: anchor.maxY - offset - size.height,
            width: size.width,
            height: size.height
        )
        return fit(frame, into: visibleFrames)
    }

    private static func bestScreen(for frame: CGRect, among visibleFrames: [CGRect]) -> CGRect? {
        let overlaps = visibleFrames.map { screen -> CGFloat in
            let overlap = screen.intersection(frame)
            return overlap.isNull ? 0 : overlap.width * overlap.height
        }
        guard let largest = overlaps.max(), largest > 0, let index = overlaps.firstIndex(of: largest) else {
            return visibleFrames.first
        }
        return visibleFrames[index]
    }
}
