import AtelierCore
import Testing

struct ShortcutRulesTests {
    private let standard = ShortcutBindings.standard

    private func keys(_ character: String, _ keyCode: UInt16, _ modifiers: KeyModifiers) -> KeyCombination {
        KeyCombination(.character(character, keyCode: keyCode), modifiers)
    }

    @Test func theDefaultsHaveNoProblem() {
        #expect(ShortcutRules.problems(in: standard).isEmpty)
    }

    @Test func aKeyAloneIsRefusedButAFunctionKey() {
        #expect(ShortcutRules.problem(with: keys("k", 40, []), for: .action(.launchTask), in: standard) == .needsModifier)
        #expect(ShortcutRules.problem(with: KeyCombination(.escape, []), for: .action(.launchTask), in: standard) == .needsModifier)
        #expect(ShortcutRules.problem(with: KeyCombination(.f6, []), for: .action(.launchTask), in: standard) == nil)
    }

    @Test(arguments: [
        KeyModifiers.option,
        KeyModifiers.shift,
        [KeyModifiers.option, .shift],
    ])
    func optionOrShiftWithACharacterIsRefused(modifiers: KeyModifiers) {
        // ⌥5 types `{` on a French keyboard.
        #expect(ShortcutRules.problem(with: keys("5", 23, modifiers), for: .action(.overview), in: standard) == .typesCharacter)
    }

    @Test func theWidgetKeysOfThePrototypeTypeCharacters() {
        // The prototype's ⌥⇧1 to ⌥⇧9: ⌥⇧ with a digit types a character on French layouts.
        #expect(ShortcutRules.problem(with: keys("1", 18, [.option, .shift]), for: .action(.attachAgent), in: standard) == .typesCharacter)
    }

    @Test func optionSpaceStaysAllowedButShiftSpaceTypesASpace() {
        var bindings = standard
        bindings.set(nil, for: .voiceLabHoldToTalk)
        #expect(ShortcutRules.problem(with: KeyCombination(.space, .option), for: .action(.voiceLabHoldToTalk), in: bindings) == nil)
        #expect(ShortcutRules.problem(with: KeyCombination(.space, .shift), for: .action(.voiceLabHoldToTalk), in: bindings) == .typesCharacter)
    }

    @Test func controlOrCommandMakesACharacterKeyAShortcut() {
        #expect(ShortcutRules.problem(with: keys("k", 40, [.control, .option]), for: .action(.overview), in: standard) == nil)
        #expect(ShortcutRules.problem(with: keys("k", 40, [.option, .command]), for: .action(.launchTask), in: standard) == nil)
    }

    @Test func keysOfMacOSOrOfTheStandardMenusAreRefused() {
        #expect(ShortcutRules.problem(with: keys("q", 12, .command), for: .action(.launchTask), in: standard) == .reserved(.quit))
        #expect(ShortcutRules.problem(with: KeyCombination(.space, .command), for: .action(.overview), in: standard) == .reserved(.spotlight))
        #expect(ShortcutRules.problem(with: KeyCombination(.tab, .command), for: .action(.nextWaitingTask), in: standard) == .reserved(.switchApps))
        #expect(ShortcutRules.problem(with: KeyCombination(.upArrow, .control), for: .action(.overview), in: standard) == .reserved(.missionControl))
    }

    @Test func aStandardMenuItemIsFoundByItsCharacterOnAnyLayout() {
        // ⌘Q pressed on a French keyboard: the Q key sits where a US keyboard has A.
        let frenchQuit = KeyCombination(ShortcutKey(keyCode: 0, character: "q"), .command)
        #expect(ShortcutRules.problem(with: frenchQuit, for: .action(.launchTask), in: standard) == .reserved(.quit))
    }

    @Test func keysAnotherShortcutUsesAreRefused() {
        let commandN = keys("n", 45, .command)
        #expect(ShortcutRules.problem(with: commandN, for: .action(.launchTask), in: standard) == .usedBy(.action(.newTask)))
    }

    @Test func aShortcutMayKeepItsOwnKeys() {
        let commandN = keys("n", 45, .command)
        #expect(ShortcutRules.problem(with: commandN, for: .action(.newTask), in: standard) == nil)
    }

    @Test func aShortcutMayTakeTheKeysOfOneThatIsOff() {
        var bindings = standard
        bindings.set(nil, for: .newTask)
        #expect(ShortcutRules.problem(with: keys("n", 45, .command), for: .action(.launchTask), in: bindings) == nil)
    }

    @Test func anActionCannotTakeATaskKey() {
        let taskThree = keys("3", 20, [.control, .option])
        #expect(ShortcutRules.problem(with: taskThree, for: .action(.launchTask), in: standard) == .usedBy(.taskNumbers))
    }

    @Test func aTaskKeyRecordedOnAFrenchKeyboardIsStillTheTaskKey() {
        let frenchTaskOne = KeyCombination(ShortcutKey(keyCode: 18, character: "&"), [.control, .option])
        #expect(ShortcutRules.problem(with: frenchTaskOne, for: .action(.launchTask), in: standard) == .usedBy(.taskNumbers))
    }

    @Test func theTaskKeysTakeModifiersWithADigit() {
        #expect(ShortcutRules.problem(with: keys("4", 21, [.control, .command]), for: .taskNumbers, in: standard) == nil)
        #expect(ShortcutRules.problem(with: keys("k", 40, [.control, .command]), for: .taskNumbers, in: standard) == .notADigit)
    }

    @Test func theTaskKeysCannotBeOptionAlone() {
        #expect(ShortcutRules.problem(with: keys("1", 18, .option), for: .taskNumbers, in: standard) == .typesCharacter)
    }

    @Test func theTaskKeysCannotCoverTheScreenshotKeys() {
        #expect(ShortcutRules.problem(with: keys("1", 18, [.shift, .command]), for: .taskNumbers, in: standard) == .reserved(.screenshot))
    }

    @Test func theTaskKeysCannotCoverAnotherShortcut() {
        var bindings = standard
        bindings.set(keys("7", 26, [.control, .command]), for: .launchTask)
        #expect(ShortcutRules.problem(with: keys("1", 18, [.control, .command]), for: .taskNumbers, in: bindings) == .usedBy(.action(.launchTask)))
    }

    @Test func savedShortcutsThatCollideAreBothFlagged() {
        var bindings = standard
        // As if an update had given Detach Agent the keys a user already gave Launch.
        bindings.set(keys("k", 40, .command), for: .launchTask)
        bindings.set(keys("k", 40, .command), for: .detachAgent)

        let problems = ShortcutRules.problems(in: bindings)

        #expect(problems[.action(.launchTask)] == .usedBy(.action(.detachAgent)))
        #expect(problems[.action(.detachAgent)] == .usedBy(.action(.launchTask)))
        #expect(problems.count == 2)
    }

    @Test func aGlobalShortcutNeedsKeysAppsLeaveFree() {
        // ⌃C interrupts every terminal; registered exclusively it would never reach one.
        #expect(ShortcutRules.problem(with: keys("c", 8, .control), for: .action(.overview), in: standard) == .tooFewModifiers)
        #expect(ShortcutRules.problem(with: keys("o", 31, .command), for: .action(.newUpcomingTask), in: standard) == .tooFewModifiers)
        #expect(ShortcutRules.problem(with: keys("k", 40, [.control, .option]), for: .action(.overview), in: standard) == nil)
        #expect(ShortcutRules.problem(with: keys("k", 40, [.shift, .command]), for: .action(.overview), in: standard) == nil)
        #expect(ShortcutRules.problem(with: KeyCombination(.f6, []), for: .action(.overview), in: standard) == .tooFewModifiers)
        #expect(ShortcutRules.problem(with: KeyCombination(.f6, .control), for: .action(.overview), in: standard) == nil)
    }

    @Test func theTaskKeysCannotBeCommandAlone() {
        #expect(ShortcutRules.problem(with: keys("1", 18, .command), for: .taskNumbers, in: standard) == .tooFewModifiers)
    }

    @Test(arguments: [
        KeyCombination(.leftArrow, .shift),
        KeyCombination(.delete, .option),
        KeyCombination(.returnKey, .shift),
        KeyCombination(.home, .command),
        KeyCombination(.pageDown, .option),
    ])
    func oneModifierWithATextEditingKeyIsRefusedEverywhere(keys: KeyCombination) {
        #expect(ShortcutRules.problem(with: keys, for: .action(.overview), in: standard) == .textEditing)
        #expect(ShortcutRules.problem(with: keys, for: .action(.detachAgent), in: standard) == .textEditing)
    }

    @Test func shiftWithCommandOrOptionAndAnEditingKeySelectsText() {
        #expect(ShortcutRules.problem(with: KeyCombination(.leftArrow, [.shift, .command]), for: .action(.overview), in: standard) == .textEditing)
        #expect(ShortcutRules.problem(with: KeyCombination(.rightArrow, [.shift, .option]), for: .action(.detachAgent), in: standard) == .textEditing)
        #expect(ShortcutRules.problem(with: KeyCombination(.upArrow, [.shift, .command]), for: .action(.allowPermission), in: standard) == .textEditing)
        #expect(ShortcutRules.problem(with: KeyCombination(.end, [.shift, .option]), for: .action(.detachAgent), in: standard) == .textEditing)
    }

    @Test func commandReturnIsNotTextEditing() {
        var bindings = standard
        bindings.set(nil, for: .sendMessage)
        #expect(ShortcutRules.problem(with: KeyCombination(.returnKey, .command), for: .action(.detachAgent), in: bindings) == nil)
    }

    @Test(arguments: [
        KeyCombination(.f5, []),
        KeyCombination(.returnKey, .command),
        KeyCombination(.returnKey, [.option, .command]),
        KeyCombination(.tab, [.option, .command]),
        KeyCombination(.character("y", keyCode: 16), [.control, .option]),
    ])
    func allowingTakesADeliberateChord(keys: KeyCombination) {
        var bindings = standard
        bindings.set(nil, for: .sendMessage)
        #expect(ShortcutRules.problem(with: keys, for: .action(.allowPermission), in: bindings) == .allowNeedsChord)
    }

    @Test func allowingTakesCommandWithAnotherModifier() {
        #expect(ShortcutRules.problem(with: keys("y", 16, [.shift, .command]), for: .action(.allowPermission), in: standard) == nil)
    }

    @Test func restoringADefaultAnotherShortcutTookIsRefused() {
        var bindings = standard
        bindings.set(keys("m", 46, [.control, .option]), for: .newUpcomingTask)
        bindings.set(keys("n", 45, [.control, .option]), for: .overview)
        #expect(ShortcutRules.problemRestoringDefault(of: .action(.newUpcomingTask), in: bindings) == .usedBy(.action(.overview)))
        #expect(ShortcutRules.problemRestoringDefault(of: .action(.launchTask), in: bindings) == nil)
        #expect(ShortcutRules.problemRestoringDefault(of: .action(.detachAgent), in: bindings) == nil)
    }

    @Test func restoringTheTaskKeysChecksTheirNineKeys() {
        var bindings = standard
        bindings.setTaskNumberModifiers([.control, .command])
        bindings.set(keys("5", 23, [.control, .option]), for: .overview)
        #expect(ShortcutRules.problemRestoringDefault(of: .taskNumbers, in: bindings) == .usedBy(.action(.overview)))
    }

    @Test func aSavedShortcutTheRulesRefuseGetsItsDefaultBack() {
        var saved = ShortcutBindings()
        saved.set(KeyCombination(.leftArrow, [.shift, .command]), for: .overview)
        let applicable = ShortcutRules.applicable(saved)
        #expect(applicable.isDefault(.action(.overview)))
        #expect(ShortcutRules.problems(in: saved)[.action(.overview)] == .textEditing)
    }

    @Test func aRefusedShortcutWhoseDefaultIsTakenGetsNone() throws {
        let overviewDefault = try #require(ShortcutAction.overview.defaultKeys)
        var saved = ShortcutBindings()
        saved.set(KeyCombination(.leftArrow, [.shift, .command]), for: .overview)
        saved.set(overviewDefault, for: .launchTask)
        let applicable = ShortcutRules.applicable(saved)
        #expect(applicable.keys(for: .overview) == nil)
        #expect(applicable.keys(for: .launchTask) == overviewDefault)
        #expect(ShortcutRules.problems(in: applicable).isEmpty)
    }

    @Test func validShortcutsAreAppliedAsSaved() {
        var saved = ShortcutBindings()
        saved.set(KeyCombination(.character("k", keyCode: 40), [.control, .option, .command]), for: .overview)
        #expect(ShortcutRules.applicable(saved) == saved)
    }
}
