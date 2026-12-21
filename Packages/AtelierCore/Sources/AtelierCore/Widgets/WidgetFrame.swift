import CoreGraphics

/// Where a detached widget's window was, in AppKit screen coordinates (y grows upward). It
/// says nothing of the Space: no public API reads or restores one (docs/phase-0/spaces.md).
public struct WidgetFrame: Sendable, Codable, Equatable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public init(_ rect: CGRect) {
        self.init(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height)
    }

    public var rect: CGRect {
        CGRect(x: x, y: y, width: width, height: height)
    }

    /// A window can only be placed with a positive size.
    public var isUsable: Bool {
        width > 0 && height > 0 && [x, y, width, height].allSatisfy(\.isFinite)
    }
}
