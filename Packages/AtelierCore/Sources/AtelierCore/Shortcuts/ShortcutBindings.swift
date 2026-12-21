/// The keys of every shortcut: the defaults, with the user's changes on top. Only the changes
/// are saved, so that a shortcut the user never touched follows a new default.
public struct ShortcutBindings: Hashable, Sendable, Codable {
    private var actions: [ShortcutAction: ShortcutChoice<KeyCombination>] = [:]
    private var taskNumbers: ShortcutChoice<KeyModifiers>?

    public init() {}

    public static let standard = ShortcutBindings()

    public func keys(for action: ShortcutAction) -> KeyCombination? {
        guard let choice = actions[action] else { return action.defaultKeys }
        return choice.keys
    }

    /// The modifiers held with a digit to go to a task, or `nil` when those keys are off.
    public var taskNumberModifiers: KeyModifiers? {
        guard let taskNumbers else { return ShortcutSlot.defaultTaskModifiers }
        return taskNumbers.keys
    }

    /// The keys that go to task `number`, from 1 to 9.
    public func keys(forTask number: Int) -> KeyCombination? {
        guard let modifiers = taskNumberModifiers, let digit = ShortcutKey.digit(number) else { return nil }
        return KeyCombination(digit, modifiers)
    }

    /// `nil` turns the shortcut off. The default keys remove the change.
    public mutating func set(_ keys: KeyCombination?, for action: ShortcutAction) {
        if keys == action.defaultKeys {
            actions[action] = nil
        } else {
            actions[action] = keys.map(ShortcutChoice.keys) ?? .off
        }
    }

    public mutating func setTaskNumberModifiers(_ modifiers: KeyModifiers?) {
        if modifiers == ShortcutSlot.defaultTaskModifiers {
            taskNumbers = nil
        } else {
            taskNumbers = modifiers.map(ShortcutChoice.keys) ?? .off
        }
    }

    public mutating func reset(_ slot: ShortcutSlot) {
        switch slot {
        case .action(let action): actions[action] = nil
        case .taskNumbers: taskNumbers = nil
        }
    }

    public func isDefault(_ slot: ShortcutSlot) -> Bool {
        switch slot {
        case .action(let action): actions[action] == nil
        case .taskNumbers: taskNumbers == nil
        }
    }

    /// Every shortcut that has keys, the task family as its nine keys.
    public var assigned: [(slot: ShortcutSlot, keys: KeyCombination)] {
        var assigned: [(slot: ShortcutSlot, keys: KeyCombination)] = ShortcutAction.allCases.compactMap { action in
            keys(for: action).map { (ShortcutSlot.action(action), $0) }
        }
        for number in 1...9 {
            if let keys = keys(forTask: number) {
                assigned.append((.taskNumbers, keys))
            }
        }
        return assigned
    }

    // MARK: Codable

    private enum CodingKeys: String, CodingKey {
        case actions, taskNumbers
    }

    private struct ActionName: CodingKey {
        var stringValue: String
        var intValue: Int? { nil }

        init(stringValue: String) {
            self.stringValue = stringValue
        }

        init?(intValue: Int) {
            nil
        }
    }

    /// Each saved change is read on its own: an action the app no longer has, or an entry that
    /// cannot be read, is dropped instead of losing every other change.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let saved = try? container.nestedContainer(keyedBy: ActionName.self, forKey: .actions) {
            for name in saved.allKeys {
                guard let action = ShortcutAction(rawValue: name.stringValue),
                      let choice = try? saved.decode(ShortcutChoice<KeyCombination>.self, forKey: name)
                else { continue }
                actions[action] = choice
            }
        }
        if container.contains(.taskNumbers) {
            taskNumbers = try? container.decode(ShortcutChoice<KeyModifiers>.self, forKey: .taskNumbers)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        let saved = Dictionary(uniqueKeysWithValues: actions.map { ($0.key.rawValue, $0.value) })
        try container.encode(saved, forKey: .actions)
        if let taskNumbers {
            try container.encode(taskNumbers, forKey: .taskNumbers)
        }
    }
}
