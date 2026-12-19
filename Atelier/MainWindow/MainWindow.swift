import SwiftUI

struct MainWindow: View {
    var body: some View {
        NavigationSplitView {
            List {}
                .overlay {
                    ContentUnavailableView("No Tasks", systemImage: "tray")
                }
                .navigationSplitViewColumnWidth(min: 200, ideal: 232, max: 320)
        } detail: {
            ContentUnavailableView(
                "No Task Selected",
                systemImage: "sidebar.left",
                description: Text("Tasks and their agent sessions will show up here.")
            )
        }
    }
}

#Preview {
    MainWindow()
}
