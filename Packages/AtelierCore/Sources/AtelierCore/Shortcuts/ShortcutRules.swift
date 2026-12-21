/// Which keys can be a shortcut of the app, and which of its shortcuts collide.
public enum ShortcutRules {
    /// What is wrong with `keys` for `slot`, given the other shortcuts, or `nil` when they can
    /// be used. For the task family, `keys` is the modifiers with any digit from 1 to 9.
    public static func problem(with keys: KeyCombination, for slot: ShortcutSlot, in bindings: ShortcutBindings) -> ShortcutProblem? {
        if slot == .taskNumbers, keys.key.digit == nil {
            return .notADigit
        }
        let candidates = slot == .taskNumbers
            ? (1...9).compactMap { ShortcutKey.digit($0).map { KeyCombination($0, keys.modifiers) } }
            : [keys]
        for candidate in candidates {
            if let problem = intrinsicProblem(with: candidate, for: slot) {
                return problem
            }
        }
        for (other, otherKeys) in bindings.assigned where other != slot {
            if candidates.contains(where: { KeyCombination.collide($0, slot.scope, otherKeys, other.scope) }) {
                return .usedBy(other)
            }
        }
        return nil
    }

    /// What is wrong with giving `slot` its default keys again, given the other shortcuts, such
    /// as another shortcut that took them meanwhile. `nil` when it has no default.
    public static func problemRestoringDefault(of slot: ShortcutSlot, in bindings: ShortcutBindings) -> ShortcutProblem? {
        let defaultKeys: KeyCombination? = switch slot {
        case .action(let action): action.defaultKeys
        case .taskNumbers: ShortcutKey.digit(1).map { KeyCombination($0, ShortcutSlot.defaultTaskModifiers) }
        }
        return defaultKeys.flatMap { problem(with: $0, for: slot, in: bindings) }
    }

    /// The problems of the shortcuts as they are, such as a saved shortcut that a new default
    /// or a new reserved key now collides with. Both shortcuts of a collision are listed.
    public static func problems(in bindings: ShortcutBindings) -> [ShortcutSlot: ShortcutProblem] {
        var problems: [ShortcutSlot: ShortcutProblem] = [:]
        let assigned = bindings.assigned
        for (index, entry) in assigned.enumerated() where problems[entry.slot] == nil {
            if let problem = intrinsicProblem(with: entry.keys, for: entry.slot) {
                problems[entry.slot] = problem
                continue
            }
            for other in assigned[(index + 1)...] where other.slot != entry.slot {
                if KeyCombination.collide(entry.keys, entry.slot.scope, other.keys, other.slot.scope) {
                    problems[entry.slot] = .usedBy(other.slot)
                    problems[other.slot] = problems[other.slot] ?? .usedBy(entry.slot)
                    break
                }
            }
        }
        return problems
    }

    /// The shortcuts the app acts on: a saved shortcut with a problem, such as one a newer
    /// rule refuses, gets its default keys back, or none when its default has a problem too.
    /// A shortcut that has no problem is never moved for another one's default. Settings still
    /// shows the problem from the saved shortcuts.
    public static func applicable(_ bindings: ShortcutBindings) -> ShortcutBindings {
        var applicable = bindings
        let broken = ShortcutSlot.all.filter(problems(in: bindings).keys.contains)
        for slot in broken {
            applicable.reset(slot)
        }
        for slot in broken where problems(in: applicable)[slot] != nil {
            switch slot {
            case .action(let action): applicable.set(nil, for: action)
            case .taskNumbers: applicable.setTaskNumberModifiers(nil)
            }
        }
        return applicable
    }

    /// What is wrong with the keys for `slot` whatever the other shortcuts are.
    static func intrinsicProblem(with keys: KeyCombination, for slot: ShortcutSlot) -> ShortcutProblem? {
        let modifiers = keys.modifiers
        let named = keys.key.named
        if modifiers.isEmpty {
            if slot == .action(.allowPermission) { return .allowNeedsChord }
            if slot.scope == .global { return .tooFewModifiers }
            if named?.isFunctionKey != true { return .needsModifier }
        }
        if let reserved = ReservedShortcut.reserving(keys, scope: slot.scope) {
            return .reserved(reserved)
        }
        if named?.isTextEditing == true, editsText(modifiers) {
            return .textEditing
        }
        // ⇧↩, ⌥↩ and ⌃↩ insert a line break in many text views. ⌘↩ inserts nothing: apps use it
        // to send or to confirm, as Send Message does.
        if modifiers.count == 1, named == .returnKey, modifiers != .command {
            return .textEditing
        }
        if keys.key.typesCharacter, modifiers.isDisjoint(with: [.control, .command]) {
            // ⌥Space types a non-breaking space, which few people type on purpose: it stays
            // allowed, as the plan's push-to-talk key. Any other character would be lost, such
            // as `{` on French ⌥5.
            let isOptionSpace = keys.key.named == .space && modifiers.contains(.option)
            if isOptionSpace == false {
                return .typesCharacter
            }
        }
        if slot == .action(.allowPermission), allowsPermission(keys) == false {
            return .allowNeedsChord
        }
        if slot.scope == .global, isStrongEnoughEverywhere(keys) == false {
            return .tooFewModifiers
        }
        return nil
    }

    /// Text views move by word, line or page with one modifier and an arrow, Home, End or Page
    /// Up/Down, and extend the selection with ⇧ added to ⌘ or ⌥ (⇧⌘← selects to the start of
    /// the line). Taking those keys takes moving and selecting away from text fields.
    private static func editsText(_ modifiers: KeyModifiers) -> Bool {
        if modifiers.count == 1 {
            return true
        }
        let selectsFurther: KeyModifiers = [.shift, .command]
        let selectsByWord: KeyModifiers = [.shift, .option]
        return modifiers == selectsFurther || modifiers == selectsByWord
    }

    /// Allowing runs what the agent asked for, so it takes ⌘ with another modifier, and never
    /// Return, Space or Tab, which a user typing elsewhere presses all the time.
    private static func allowsPermission(_ keys: KeyCombination) -> Bool {
        let named = keys.key.named
        let isTypingKey = named == .returnKey || named == .space || named == .tab
        return keys.modifiers.contains(.command) && keys.modifiers.count >= 2 && isTypingKey == false
    }

    /// A global shortcut is registered exclusively: its keys no longer reach any other app. So
    /// it holds two of ⌃⌥⌘, or ⇧ with ⌃ or ⌘, which apps leave free. Tab, Space and the function
    /// keys need only one modifier, as in the defaults ⌃⇥ and ⌥Space.
    private static func isStrongEnoughEverywhere(_ keys: KeyCombination) -> Bool {
        let modifiers = keys.modifiers
        if modifiers.intersection([.control, .option, .command]).count >= 2 {
            return true
        }
        if modifiers.contains(.shift), modifiers.isDisjoint(with: [.control, .command]) == false {
            return true
        }
        let named = keys.key.named
        return modifiers.isEmpty == false && (named == .tab || named == .space || named?.isFunctionKey == true)
    }
}
