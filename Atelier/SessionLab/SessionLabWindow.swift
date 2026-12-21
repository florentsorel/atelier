import AtelierCore
import SwiftUI
import UniformTypeIdentifiers

/// A window to check, during phase 0, that the app can drive Claude Code.
struct SessionLabWindow: View {
    @State private var model = SessionLabModel()
    @State private var isChoosingFolder = false

    var body: some View {
        VStack(spacing: 0) {
            transcript
            if model.state.pendingPermissions.isEmpty == false {
                permissions
            }
            Divider()
            composer
        }
        .navigationTitle("Session Lab")
        .toolbar(removing: .title)
        .toolbar { toolbar }
        .fileImporter(isPresented: $isChoosingFolder, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result {
                model.workingDirectory = url
            }
        }
        .onDisappear {
            Task { await model.stop() }
        }
    }

    private var transcript: some View {
        ScrollViewReader { proxy in
            List(model.transcript.entries) { entry in
                TranscriptRow(entry: entry)
                    .id(entry.id)
            }
            .overlay {
                if model.transcript.isEmpty {
                    emptyState
                }
            }
            .onChange(of: model.transcript.entries.last?.id) { _, last in
                if let last {
                    proxy.scrollTo(last, anchor: .bottom)
                }
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if let problem = model.problem {
            ContentUnavailableView {
                Label("Could Not Start", systemImage: "exclamationmark.triangle")
            } description: {
                Text(problem.message)
            }
        } else if model.workingDirectory == nil {
            ContentUnavailableView {
                Label("Choose a Folder", systemImage: "folder")
            } description: {
                Text("Claude Code runs in the folder you choose, with your usual settings.")
            } actions: {
                Button("Choose Folder…") { isChoosingFolder = true }
            }
        } else if model.isLaunching {
            ProgressView("Starting Claude Code…")
        } else if model.isRunning {
            ContentUnavailableView {
                Label("Session Started", systemImage: "text.bubble")
            } description: {
                Text("Send Claude Code a message to begin.")
            }
        } else {
            ContentUnavailableView {
                Label("Ready to Start", systemImage: "play")
            } description: {
                Text("Start a session, then send it a message.")
            }
        }
    }

    private var permissions: some View {
        VStack(spacing: 8) {
            ForEach(model.state.pendingPermissions) { request in
                PermissionRequestCard(request: request, isAnswerable: model.state.canAnswer(requestID: request.id)) { allow in
                    Task { await model.answer(request, allow: allow) }
                }
            }
        }
        .padding(12)
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let problem = model.problem, model.transcript.isEmpty == false {
                Label(problem.message, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(Color(.stateErrorText))
                    .font(.callout)
            }
            HStack(alignment: .bottom) {
                TextField("Message", text: $model.draft, axis: .vertical)
                    .lineLimit(1...6)
                    .textFieldStyle(.roundedBorder)
                    .disabled(model.isRunning == false)
                    .onSubmit { Task { await model.send() } }
                Button("Send") { Task { await model.send() } }
                    .keyboardShortcut(AppShortcuts.sendMessage)
                    .disabled(model.canSend == false)
            }
        }
        .padding(12)
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            SessionLabTitle(
                folder: model.workingDirectory,
                status: model.hasLaunched ? model.state.status : nil
            )
            .padding(.leading, 8)
        }
        .sharedBackgroundVisibility(.hidden)
        ToolbarSpacer(.flexible)
        ToolbarItemGroup(placement: .primaryAction) {
            Button("Choose Folder…", systemImage: "folder") { isChoosingFolder = true }
                .disabled(model.isRunning)
            if model.isRunning {
                Button("Interrupt", systemImage: "pause") { Task { await model.interrupt() } }
                    .keyboardShortcut(AppShortcuts.interruptTurn)
                    .disabled(model.canInterrupt == false)
                Button("Stop Session", systemImage: "stop") { Task { await model.stop() } }
            } else {
                Button("Start Session", systemImage: "play") { Task { await model.start() } }
                    .disabled(model.canStart == false)
            }
        }
    }
}

#Preview {
    SessionLabWindow()
        .frame(width: 760, height: 560)
}
