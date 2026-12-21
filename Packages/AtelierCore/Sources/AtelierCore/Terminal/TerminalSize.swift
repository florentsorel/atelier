/// The size of a terminal's grid, which a program in it reads to lay out its output.
public struct TerminalSize: Sendable, Equatable {
    public var columns: Int
    public var rows: Int

    public init(columns: Int, rows: Int) {
        self.columns = columns
        self.rows = rows
    }

    /// The size a terminal gets before its view has measured itself.
    public static let standard = TerminalSize(columns: 80, rows: 24)

    /// A grid of at least one cell, in the range the kernel stores.
    var clamped: TerminalSize {
        TerminalSize(
            columns: min(max(columns, 1), Int(UInt16.max)),
            rows: min(max(rows, 1), Int(UInt16.max))
        )
    }
}
