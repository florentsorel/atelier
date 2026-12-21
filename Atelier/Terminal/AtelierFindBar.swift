import AppKit
import SwiftTerm

/// The terminal's find bar. SwiftTerm's own bar has its words in English only; this one takes
/// them from the String Catalog. Its options are in the search field's menu, so that it fits a
/// narrow terminal.
final class AtelierFindBar: NSVisualEffectView, TerminalFindBar, NSSearchFieldDelegate {
    weak var findBarDelegate: TerminalFindBarDelegate?

    private let searchField = NSSearchField()
    private let status = NSTextField(labelWithString: "")
    private(set) var options = SearchOptions()
    private var leadingLimit: NSLayoutConstraint?

    var searchText: String {
        get { searchField.stringValue }
        set { searchField.stringValue = newValue }
    }

    var showsMatchCount: Bool { true }

    init() {
        super.init(frame: .zero)
        material = .popover
        blendingMode = .withinWindow
        state = .active
        wantsLayer = true
        layer?.cornerRadius = 8
        layer?.masksToBounds = true

        searchField.placeholderString = String(localized: "Find", comment: "Placeholder of the terminal's find field.")
        searchField.delegate = self
        searchField.sendsSearchStringImmediately = true
        searchField.target = self
        searchField.action = #selector(findFromField)
        searchField.setContentHuggingPriority(.defaultLow, for: .horizontal)
        searchField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        status.textColor = .secondaryLabelColor
        status.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        status.setContentCompressionResistancePriority(.required, for: .horizontal)

        let previous = Self.button(symbol: "chevron.up", label: String(localized: "Previous", comment: "Button of the terminal's find bar that selects the previous match."), action: #selector(findPrevious))
        let next = Self.button(symbol: "chevron.down", label: String(localized: "Next", comment: "Button of the terminal's find bar that selects the next match."), action: #selector(findNext))
        let done = Self.button(symbol: "xmark", label: String(localized: "Close Find Bar", comment: "Button of the terminal's find bar that hides it."), action: #selector(close))
        for button in [previous, next, done] {
            button.target = self
        }
        updateOptionsMenu()

        let stack = NSStackView(views: [searchField, status, previous, next, done])
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -6),
            searchField.widthAnchor.constraint(greaterThanOrEqualToConstant: 120),
            searchField.widthAnchor.constraint(lessThanOrEqualToConstant: 240),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// SwiftTerm pins the bar to the terminal's top trailing corner; it must not go past the
    /// leading edge of a narrow terminal either.
    override func viewDidMoveToSuperview() {
        super.viewDidMoveToSuperview()
        leadingLimit?.isActive = false
        leadingLimit = superview.map { leadingAnchor.constraint(greaterThanOrEqualTo: $0.leadingAnchor, constant: 8) }
        leadingLimit?.isActive = true
    }

    func focusSearchField() {
        window?.makeFirstResponder(searchField)
    }

    func setFindStatus(_ findStatus: TerminalFindStatus) {
        status.stringValue = switch findStatus {
        case .none, .found:
            ""
        case .matches(let current, let total, let capped):
            Self.count(current: current, total: total, capped: capped)
        case .notFound:
            String(localized: "Not Found", comment: "Shown in the terminal's find bar when the query matches nothing.")
        case .message(let message):
            message
        }
    }

    /// The controls show the arrow; the field keeps its I-beam over its text.
    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .arrow)
    }

    func controlTextDidChange(_ notification: Notification) {
        findBarDelegate?.findBarSearchTextChanged(self)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        switch commandSelector {
        case #selector(NSResponder.cancelOperation(_:)):
            close()
            return true
        case #selector(NSResponder.insertNewline(_:)):
            findFromField()
            return true
        default:
            return false
        }
    }

    // MARK: Private

    @objc private func findFromField() {
        let backward = NSApp.currentEvent?.modifierFlags.contains(.shift) == true
        findBarDelegate?.findBar(self, findNext: backward == false)
    }

    @objc private func findPrevious() {
        findBarDelegate?.findBar(self, findNext: false)
    }

    @objc private func findNext() {
        findBarDelegate?.findBar(self, findNext: true)
    }

    @objc private func close() {
        findBarDelegate?.findBarClose(self)
    }

    private enum Option: Int, CaseIterable {
        case caseSensitive, regularExpression, wholeWord

        var title: String {
            switch self {
            case .caseSensitive: String(localized: "Match Case", comment: "Option of the terminal's find bar: tells upper and lower case apart.")
            case .regularExpression: String(localized: "Regular Expression", comment: "Option of the terminal's find bar: the query is a regular expression.")
            case .wholeWord: String(localized: "Whole Words", comment: "Option of the terminal's find bar: only whole words match.")
            }
        }

        var keyPath: WritableKeyPath<SearchOptions, Bool> {
            switch self {
            case .caseSensitive: \.caseSensitive
            case .regularExpression: \.regex
            case .wholeWord: \.wholeWord
            }
        }
    }

    /// The search field copies its menu when it is set, so the menu is set again whenever an
    /// option changes, with the options' new states.
    private func updateOptionsMenu() {
        let menu = NSMenu()
        for option in Option.allCases {
            let item = NSMenuItem(title: option.title, action: #selector(toggleOption(_:)), keyEquivalent: "")
            item.target = self
            item.tag = option.rawValue
            item.state = options[keyPath: option.keyPath] ? .on : .off
            menu.addItem(item)
        }
        searchField.searchMenuTemplate = menu
    }

    @objc private func toggleOption(_ item: NSMenuItem) {
        guard let option = Option(rawValue: item.tag) else { return }
        options[keyPath: option.keyPath].toggle()
        updateOptionsMenu()
        findBarDelegate?.findBarOptionsChanged(self)
    }

    private static func button(symbol: String, label: String, action: Selector) -> NSButton {
        let button = NSButton(image: NSImage(systemSymbolName: symbol, accessibilityDescription: label) ?? NSImage(), target: nil, action: action)
        button.bezelStyle = .texturedRounded
        button.controlSize = .small
        button.toolTip = label
        button.setAccessibilityLabel(label)
        return button
    }

    private static func count(current: Int, total: Int, capped: Bool) -> String {
        switch (current > 0, capped) {
        case (true, false):
            String(localized: "\(current) of \(total)", comment: "Position of the selected match in the terminal's find bar, such as 3 of 12.")
        case (true, true):
            String(localized: "\(current) of \(total)+", comment: "Position of the selected match in the terminal's find bar when there are more matches than counted, such as 3 of 1000+.")
        case (false, false):
            String(localized: "\(total) matches", comment: "Number of matches in the terminal's find bar when none is selected.")
        case (false, true):
            String(localized: "\(total)+ matches", comment: "Number of matches in the terminal's find bar when there are more than counted.")
        }
    }
}
