import CoreGraphics

/// What the window server tells any app about a window on the active Space, without the Screen
/// Recording permission: no title, no content.
public struct OnScreenWindow: Sendable, Equatable {
    /// The window level. Regular app windows are at 0.
    public let layer: Int
    /// In global display coordinates, origin at the top left of the main display.
    public let bounds: CGRect
    public let ownerProcessID: Int32

    public init(layer: Int, bounds: CGRect, ownerProcessID: Int32) {
        self.layer = layer
        self.bounds = bounds
        self.ownerProcessID = ownerProcessID
    }
}
