import AppKit
import AtelierCore
import SwiftTerm

/// SwiftTerm's view with the design system's colors and text, the keyboard of a Mac user, and a
/// buffer VoiceOver can read.
final class AtelierTerminalView: TerminalView {
    /// What VoiceOver says the terminal is, such as "Terminal of toto".
    var accessibilityName = ""

    init(textSize: TerminalTextSize) {
        super.init(frame: CGRect(x: 0, y: 0, width: 640, height: 400), font: Self.font(textSize))
        // Option types characters on most layouts: `{`, `|` and `~` on French AZERTY, `@` on
        // German. As Meta it would send Escape sequences instead, so it stays the Mac's Option.
        optionAsMetaKey = false
        nativeForegroundColor = NSColor(resource: .terminalText)
        nativeBackgroundColor = NSColor(resource: .terminalBackground)
        caretColor = NSColor(resource: .terminalText)
        selectedTextBackgroundColor = .selectedTextBackgroundColor
        // Programs pick their own colors from the standard palette, which the design system
        // does not define: text they color stays readable on the terminal's background in both
        // themes, as the design system asks of all text.
        minimumContrastRatio = 4.5
        findBarProvider = { AtelierFindBar() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    static func font(_ size: TerminalTextSize) -> NSFont {
        .monospacedSystemFont(ofSize: size.points, weight: .regular)
    }

    func apply(_ size: TerminalTextSize) {
        let font = Self.font(size)
        if self.font != font {
            self.font = font
        }
    }

    // MARK: Accessibility

    // Workaround: SwiftTerm's view tells VoiceOver nothing on macOS (its accessibility service
    // is empty in 1.99.6). The terminal shows itself as a text area whose value is the screen,
    // so that VoiceOver reads what the user sees. Remove once SwiftTerm describes its buffer.

    override func isAccessibilityElement() -> Bool {
        true
    }

    override func accessibilityRole() -> NSAccessibility.Role? {
        .textArea
    }

    override func accessibilityLabel() -> String? {
        accessibilityName
    }

    override func accessibilityValue() -> Any? {
        screenText
    }

    override func accessibilityNumberOfCharacters() -> Int {
        screenText.utf16.count
    }

    /// The rows on screen, without the spaces that fill them to the right edge.
    private var screenText: String {
        guard let snapshot = terminalContentSnapshot(region: .viewport) else { return "" }
        var rows = snapshot.rows.map { row in
            String(row.text.reversed().drop { $0 == " " }.reversed())
        }
        while rows.last?.isEmpty == true {
            rows.removeLast()
        }
        return rows.joined(separator: "\n")
    }
}
