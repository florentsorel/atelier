import SwiftUI

/// Settings › General: the project folders and the way back to the setup.
struct GeneralSettingsTab: View {
    @Bindable var settings: AppSettings
    let navigator: TaskNavigator

    var body: some View {
        Form {
            ProjectFoldersSection(settings: settings)
            Section {
                LabeledContent {
                    Button(String(localized: "Show Setup…", comment: "Button that opens the first-launch setup again.")) {
                        navigator.showSetup()
                    }
                    .disabled(navigator.isPresentingSomething)
                } label: {
                    Text("Setup", comment: "Settings row that opens the first-launch setup again.")
                    Text("The two steps of the first launch: projects, then agents.", comment: "Explanation of the Setup row in Settings.")
                }
            }
        }
        .formStyle(.grouped)
    }
}
