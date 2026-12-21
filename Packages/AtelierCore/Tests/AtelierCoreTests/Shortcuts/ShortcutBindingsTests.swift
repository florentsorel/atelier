import AtelierCore
import Foundation
import Testing

struct ShortcutBindingsTests {
    private let commandK = KeyCombination(.character("k", keyCode: 40), .command)

    @Test func everyActionStartsWithItsDefault() {
        let bindings = ShortcutBindings.standard
        for action in ShortcutAction.allCases {
            #expect(bindings.keys(for: action) == action.defaultKeys)
            #expect(bindings.isDefault(.action(action)))
        }
        #expect(bindings.taskNumberModifiers == [.control, .option])
    }

    @Test func theTaskKeysAreTheModifiersWithEachDigit() {
        let bindings = ShortcutBindings.standard
        #expect(bindings.keys(forTask: 1) == KeyCombination(.character("1", keyCode: 18), [.control, .option]))
        #expect(bindings.keys(forTask: 9)?.key.keyCode == 25)
        #expect(bindings.keys(forTask: 10) == nil)
    }

    @Test func aChangeReplacesTheDefaultUntilReset() {
        var bindings = ShortcutBindings()
        bindings.set(commandK, for: .launchTask)
        #expect(bindings.keys(for: .launchTask) == commandK)
        #expect(bindings.isDefault(.action(.launchTask)) == false)

        bindings.reset(.action(.launchTask))
        #expect(bindings.keys(for: .launchTask) == ShortcutAction.launchTask.defaultKeys)
    }

    @Test func choosingTheDefaultKeysAgainIsNoChange() {
        var bindings = ShortcutBindings()
        bindings.set(commandK, for: .launchTask)
        bindings.set(ShortcutAction.launchTask.defaultKeys, for: .launchTask)
        #expect(bindings == .standard)
    }

    @Test func aShortcutCanBeTurnedOff() {
        var bindings = ShortcutBindings()
        bindings.set(nil, for: .nextWaitingTask)
        bindings.setTaskNumberModifiers(nil)
        #expect(bindings.keys(for: .nextWaitingTask) == nil)
        #expect(bindings.taskNumberModifiers == nil)
        #expect(bindings.keys(forTask: 1) == nil)
        #expect(bindings.assigned.contains { $0.slot == .taskNumbers } == false)
    }

    @Test func anActionWithoutADefaultGetsKeys() {
        var bindings = ShortcutBindings()
        #expect(bindings.keys(for: .detachAgent) == nil)
        bindings.set(commandK, for: .detachAgent)
        #expect(bindings.keys(for: .detachAgent) == commandK)
    }

    @Test func theChangesSurviveSaving() throws {
        var bindings = ShortcutBindings()
        bindings.set(commandK, for: .launchTask)
        bindings.set(nil, for: .nextWaitingTask)
        bindings.setTaskNumberModifiers([.control, .command])

        let data = try JSONEncoder().encode(bindings)
        let loaded = try JSONDecoder().decode(ShortcutBindings.self, from: data)

        #expect(loaded == bindings)
        #expect(loaded.keys(for: .nextWaitingTask) == nil)
        #expect(loaded.taskNumberModifiers == [.control, .command])
    }

    @Test func turningTheTaskKeysOffSurvivesSaving() throws {
        var bindings = ShortcutBindings()
        bindings.setTaskNumberModifiers(nil)
        let loaded = try JSONDecoder().decode(ShortcutBindings.self, from: JSONEncoder().encode(bindings))
        #expect(loaded.taskNumberModifiers == nil)
    }

    @Test func anActionTheAppNoLongerHasIsDropped() throws {
        let saved = """
        {"actions": {"launchTask": {"key": {"keyCode": 40, "character": "k"}, "modifiers": 8}, "teleport": null}}
        """
        let loaded = try JSONDecoder().decode(ShortcutBindings.self, from: Data(saved.utf8))
        #expect(loaded.keys(for: .launchTask) == commandK)
        #expect(loaded.isDefault(.action(.nextWaitingTask)))
    }

    @Test func aCorruptEntryIsDroppedAlone() throws {
        let saved = """
        {"actions": {"launchTask": {"key": {"keyCode": 40, "character": "k"}, "modifiers": 8}, "overview": {"key": "broken"}}, "taskNumbers": "broken"}
        """
        let loaded = try JSONDecoder().decode(ShortcutBindings.self, from: Data(saved.utf8))
        #expect(loaded.keys(for: .launchTask) == commandK)
        #expect(loaded.isDefault(.action(.overview)))
        #expect(loaded.isDefault(.taskNumbers))
    }

    @Test func aSavedKeyIsReadLikeARecordedOne() throws {
        let saved = """
        {"actions": {"launchTask": {"key": {"keyCode": 40, "character": "K"}, "modifiers": 248}}}
        """
        let loaded = try JSONDecoder().decode(ShortcutBindings.self, from: Data(saved.utf8))
        #expect(loaded.keys(for: .launchTask) == commandK)
    }
}
