import Foundation

/// Cuts a byte stream into lines, keeping a partial line until its end arrives.
public struct LineBuffer: Sendable {
    private var pending = Data()

    public init() {}

    /// Adds bytes and returns the lines they complete, without their line feed.
    public mutating func append(_ data: Data) -> [String] {
        pending.append(data)
        var lines: [String] = []
        while let end = pending.firstIndex(of: 0x0A) {
            lines.append(Self.line(from: pending[pending.startIndex..<end]))
            pending.removeSubrange(pending.startIndex...end)
        }
        return lines
    }

    /// Returns the last line when the stream ends without a final line feed.
    public mutating func finish() -> String? {
        defer { pending.removeAll() }
        return pending.isEmpty ? nil : Self.line(from: pending)
    }

    private static func line(from bytes: Data) -> String {
        var line = String(decoding: bytes, as: UTF8.self)
        if line.hasSuffix("\r") {
            line.removeLast()
        }
        return line
    }
}
