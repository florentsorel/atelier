import AtelierCore
import Testing

struct KeyCombinationTests {
    @Test func symbolsFollowTheMenuOrder() {
        let keys = KeyCombination(.character("n", keyCode: 45), [.command, .shift, .option, .control])
        #expect(keys.symbols(spaceName: "Space") == "⌃⌥⇧⌘N")
    }

    @Test func namedKeysUseTheirSymbolAndSpaceItsWord() {
        #expect(KeyCombination(.tab, .control).symbols(spaceName: "Space") == "⌃⇥")
        #expect(KeyCombination(.returnKey, .command).symbols(spaceName: "Space") == "⌘↩")
        #expect(KeyCombination(.f5, []).symbols(spaceName: "Space") == "F5")
        #expect(KeyCombination(.space, .option).symbols(spaceName: "Espace") == "⌥Espace")
    }

    @Test func aRecordedCharacterIsKeptLowercased() {
        let key = ShortcutKey(keyCode: 0, character: "A")
        #expect(key.character == "a")
    }

    @Test func menusMatchTheCharacter() {
        // ⌘A recorded on a French keyboard: the A key sits where a US keyboard has Q.
        let french = KeyCombination(ShortcutKey(keyCode: 12, character: "a"), .command)
        let us = KeyCombination(.character("a", keyCode: 0), .command)
        #expect(KeyCombination.collide(french, .menu, us, .menu))
    }

    @Test func menusWithTheSameKeyPlaceButAnotherCharacterDoNotCollide() {
        let french = KeyCombination(ShortcutKey(keyCode: 12, character: "a"), .command)
        let usQ = KeyCombination(.character("q", keyCode: 12), .command)
        #expect(KeyCombination.collide(french, .menu, usQ, .menu) == false)
    }

    @Test func hotKeysMatchTheKeyPlace() {
        // ⌃⌥ with the 1 key on a French keyboard types `&`: the hot key is still task 1's.
        let french = KeyCombination(ShortcutKey(keyCode: 18, character: "&"), [.control, .option])
        let taskOne = KeyCombination(.character("1", keyCode: 18), [.control, .option])
        #expect(KeyCombination.collide(french, .global, taskOne, .global))
        #expect(KeyCombination.collide(french, .menu, taskOne, .global))
    }

    @Test func otherModifiersNeverCollide() {
        let first = KeyCombination(.character("n", keyCode: 45), .command)
        let second = KeyCombination(.character("n", keyCode: 45), [.command, .option])
        #expect(KeyCombination.collide(first, .global, second, .global) == false)
    }

    @Test func digitsAreFoundByTheirPlace() {
        #expect(ShortcutKey(keyCode: 23, character: "(").digit == 5)
        #expect(ShortcutKey.digit(9)?.keyCode == 25)
        #expect(ShortcutKey.digit(0) == nil)
        #expect(ShortcutKey(.tab).digit == nil)
    }
}
