/// What the user chose for a shortcut instead of its default.
public enum ShortcutChoice<Value: Hashable & Codable & Sendable>: Hashable, Sendable, Codable {
    case keys(Value)
    /// No shortcut.
    case off

    public var keys: Value? {
        if case .keys(let value) = self { value } else { nil }
    }

    /// Saved as the keys, or `null` for no shortcut.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        self = container.decodeNil() ? .off : .keys(try container.decode(Value.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .keys(let value): try container.encode(value)
        case .off: try container.encodeNil()
        }
    }
}
