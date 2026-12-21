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
            if let problem = intrinsicProblem(with: candidate, scope: slot.scope) {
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

    /// The problems of the shortcuts as they are, such as a saved shortcut that a new default
    /// or a new reserved key now collides with. Both shortcuts of a collision are listed.
    public static func problems(in bindings: ShortcutBindings) -> [ShortcutSlot: ShortcutProblem] {
        var problems: [ShortcutSlot: ShortcutProblem] = [:]
        let assigned = bindings.assigned
        for (index, entry) in assigned.enumerated() where problems[entry.slot] == nil {
            if let problem = intrinsicProblem(with: entry.keys, scope: entry.slot.scope) {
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

    /// What is wrong with the keys whatever the other shortcuts are.
    static func intrinsicProblem(with keys: KeyCombination, scope: ShortcutScope) -> ShortcutProblem? {
        let modifiers = keys.modifiers
        if modifiers.isEmpty, keys.key.named?.isFunctionKey != true {
            return .needsModifier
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
        if let reserved = ReservedShortcut.reserving(keys, scope: scope) {
            return .reserved(reserved)
        }
        return nil
    }
}
