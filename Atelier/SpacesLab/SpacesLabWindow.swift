import AtelierCore
import SwiftUI

/// A window to check, during phase 0, what the app can do with macOS Spaces.
struct SpacesLabWindow: View {
    @Bindable private var lab = SpacesLab.shared

    var body: some View {
        Form {
            dockedSection
            detachedSection
            attentionSection
            relaunchSection
            journalSection
        }
        .formStyle(.grouped)
        .navigationTitle(String(localized: "Spaces Lab", comment: "Title of the Spaces Lab window."))
    }

    private var dockedSection: some View {
        Section {
            if lab.board.dockedWidgets.isEmpty {
                Text("Every widget is in its own window.", comment: "Spaces Lab: no docked widget left.")
                    .foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
                    ForEach(lab.board.dockedWidgets, id: \.self) { kind in
                        DockedWidgetTile(kind: kind) { lab.detach(kind) }
                    }
                }
            }
        } header: {
            Text("Docked", comment: "Spaces Lab section: widgets inside the lab window.")
        }
    }

    private var detachedSection: some View {
        Section {
            if lab.board.detachedWidgets.isEmpty {
                Text("Detach a widget, then move its window to another Space with Mission Control.", comment: "Spaces Lab: how to start.")
                    .foregroundStyle(.secondary)
            }
            ForEach(lab.board.detachedWidgets, id: \.self) { kind in
                DetachedWidgetRow(
                    kind: kind,
                    presence: lab.presence[kind] ?? .hidden,
                    isOnAllSpaces: Binding(
                        get: { lab.isOnAllSpaces(kind) },
                        set: { lab.setOnAllSpaces(kind, $0) }
                    ),
                    show: { lab.show(kind) },
                    bringHere: { Task { await lab.bringToActiveSpace(kind) } },
                    attach: { lab.attach(kind) }
                )
            }
        } header: {
            Text("Detached", comment: "Spaces Lab section: widgets in their own windows.")
        }
    }

    private var attentionSection: some View {
        Section {
            Toggle(
                String(localized: "Show Attention Panel", comment: "Spaces Lab toggle for the floating panel."),
                isOn: Binding(get: { lab.isAttentionPanelShown }, set: { lab.setAttentionPanelShown($0) })
            )
            Toggle(isOn: $lab.hidesAttentionPanelOverFullScreen) {
                Text("Hide Over Full-Screen Apps", comment: "Spaces Lab toggle: the panel hides while another app is in full screen.")
                Text(
                    "The panel shows over full-screen apps even without the window settings for it. This hides it while a window covers a whole display.",
                    comment: "Explanation under the full-screen toggle."
                )
            }
        } header: {
            Text("Attention Panel", comment: "Spaces Lab section about the floating panel.")
        }
    }

    private var relaunchSection: some View {
        Section {
            Toggle(isOn: $lab.keepsWindowsWhenQuitting) {
                Text("Keep Windows When Quitting", comment: "Spaces Lab toggle for window restoration.")
                Text(
                    "macOS restores kept windows with their frame, on the active Space. Off follows the system setting “Close windows when quitting an application”, and the app reopens detached widgets itself. Quit and Keep Windows (⌥⌘Q) keeps them once.",
                    comment: "Explanation under the window restoration toggle."
                )
            }
        } header: {
            Text("Relaunch", comment: "Spaces Lab section about quitting and relaunching.")
        }
    }

    private var journalSection: some View {
        Section {
            if lab.events.isEmpty {
                Text("Nothing yet.", comment: "Spaces Lab: empty journal.")
                    .foregroundStyle(.secondary)
            }
            ForEach(lab.events) { event in
                LabeledContent {
                    Text(event.date, format: .dateTime.hour().minute().second())
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                } label: {
                    Text(event.message)
                        .textSelection(.enabled)
                }
            }
        } header: {
            Text("Journal", comment: "Spaces Lab section listing what the app saw.")
        }
    }
}

#Preview {
    SpacesLabWindow()
        .frame(width: 560, height: 640)
}
