/// The keys that have a name rather than a character, by virtual key code.
public enum NamedKey: UInt16, CaseIterable, Sendable {
    case tab = 0x30
    case space = 0x31
    case returnKey = 0x24
    case escape = 0x35
    case delete = 0x33
    case forwardDelete = 0x75
    case leftArrow = 0x7B
    case rightArrow = 0x7C
    case downArrow = 0x7D
    case upArrow = 0x7E
    case home = 0x73
    case end = 0x77
    case pageUp = 0x74
    case pageDown = 0x79
    case f1 = 0x7A
    case f2 = 0x78
    case f3 = 0x63
    case f4 = 0x76
    case f5 = 0x60
    case f6 = 0x61
    case f7 = 0x62
    case f8 = 0x64
    case f9 = 0x65
    case f10 = 0x6D
    case f11 = 0x67
    case f12 = 0x6F

    public init?(keyCode: UInt16) {
        self.init(rawValue: keyCode)
    }

    public var keyCode: UInt16 { rawValue }

    /// The keys that move the insertion point or delete text. With one modifier they select,
    /// jump or delete in every text field of every app.
    public var isTextEditing: Bool {
        switch self {
        case .leftArrow, .rightArrow, .upArrow, .downArrow, .home, .end, .pageUp, .pageDown, .delete, .forwardDelete: true
        default: false
        }
    }

    public var isFunctionKey: Bool {
        functionNumber != nil
    }

    /// 1 for F1, up to 12.
    public var functionNumber: Int? {
        switch self {
        case .f1: 1
        case .f2: 2
        case .f3: 3
        case .f4: 4
        case .f5: 5
        case .f6: 6
        case .f7: 7
        case .f8: 8
        case .f9: 9
        case .f10: 10
        case .f11: 11
        case .f12: 12
        default: nil
        }
    }

    /// The symbol macOS menus use. Space has a word instead, in the user's language.
    public var symbol: String? {
        switch self {
        case .tab: "⇥"
        case .space: nil
        case .returnKey: "↩"
        case .escape: "⎋"
        case .delete: "⌫"
        case .forwardDelete: "⌦"
        case .leftArrow: "←"
        case .rightArrow: "→"
        case .downArrow: "↓"
        case .upArrow: "↑"
        case .home: "↖"
        case .end: "↘"
        case .pageUp: "⇞"
        case .pageDown: "⇟"
        default: functionNumber.map { "F\($0)" }
        }
    }
}
