import AtelierCore
import SwiftUI

/// Settings › Shortcuts: every shortcut of the app, changeable.
struct ShortcutsSettingsTab: View {
    @Bindable var settings: AppSettings
    let globalShortcuts: GlobalShortcuts

    private static let anywhere: [ShortcutSlot] = [
        .action(.nextWaitingTask), .taskNumbers, .action(.overview), .action(.newUpcomingTask),
    ]
    private static let inAtelier: [ShortcutAction] = [
        .newTask, .launchTask, .interruptTurn, .stopSession, .archiveTask, .allowPermission,
        .denyPermission, .sendMessage, .detachAgent, .attachAgent, .showTerminal, .clearTerminal,
        .findInTerminal, .biggerTerminalText, .smallerTerminalText, .actualSizeTerminalText,
        .detachTerminal, .attachTerminal, .closeTerminal, .toggleAttentionPanel,
    ]

    var body: some View {
        let problems = ShortcutRules.problems(in: settings.shortcuts)
        Form {
            Section {
                ForEach(Self.anywhere, id: \.self) { slot in
                    row(slot, problems)
                }
            } header: {
                Text("Anywhere", comment: "Shortcut settings section: the global shortcuts.")
            } footer: {
                Text("These work from any app and on any Space. While Atelier runs, other apps no longer receive these keys.", comment: "Footer of the global shortcuts section.")
                    .settingsFooter()
            }
            Section {
                ForEach(Self.inAtelier, id: \.self) { action in
                    row(.action(action), problems)
                }
            } header: {
                Text("In Atelier", comment: "Shortcut settings section: the menu shortcuts.")
            }
            Section {
                row(.action(.voiceLabHoldToTalk), problems, registrationProblem: VoiceLab.shared.shortcutProblem?.message)
            } header: {
                Text("Voice Lab", comment: "Shortcut settings section: the Voice Lab's key.")
            } footer: {
                Text("Hold it to talk while the Voice Lab listens for it.", comment: "Footer of the Voice Lab shortcut section.")
                    .settingsFooter()
            }
            Section {
                HStack {
                    Text("Click a shortcut, then type the new keys. Escape cancels, Delete removes it.", comment: "How to change a shortcut, in Settings.")
                        .settingsFooter()
                    Spacer()
                    Button(String(localized: "Restore Defaults", comment: "Button that gives every shortcut its default keys again.")) {
                        settings.shortcuts = .standard
                    }
                    .disabled(settings.shortcuts == .standard)
                }
            }
        }
        .formStyle(.grouped)
    }

    private func row(_ slot: ShortcutSlot, _ problems: [ShortcutSlot: ShortcutProblem], registrationProblem: String? = nil) -> some View {
        ShortcutRow(
            slot: slot,
            settings: settings,
            globalShortcuts: globalShortcuts,
            standingProblem: problems[slot],
            registrationProblem: registrationProblem
        )
    }
}
