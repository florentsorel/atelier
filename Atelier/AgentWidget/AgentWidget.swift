import AtelierCore
import SwiftUI

/// A task's agent: its conversation, its permission requests and the field to write to it.
struct AgentWidget: View {
    let task: AtelierTask
    let library: TaskLibrary

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var conversation: AgentConversation {
        library.conversation(for: task.id)
    }

    var body: some View {
        VStack(spacing: 0) {
            if conversation.transcript.isEmpty && conversation.pendingPermissions.isEmpty {
                emptyState
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                transcript
            }
            AgentComposer(conversation: conversation, taskName: task.name)
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
                .padding(.top, 8)
        }
        .background(.background)
    }

    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    ForEach(conversation.transcript.entries) { entry in
                        TranscriptRow(entry: entry)
                            .id(entry.id)
                    }
                    ForEach(conversation.pendingPermissions) { request in
                        PermissionRequestCard(request: request, isAnswerable: conversation.canAnswer(request)) { allow in
                            Task { await conversation.answer(request, allow: allow) }
                        }
                        .id(request.id)
                    }
                    if case .waitingForAnswer(let question) = conversation.status, question.isEmpty == false {
                        QuestionCard(question: question, since: task.stateEnteredAt)
                    }
                    if let problem = conversation.problem {
                        ProblemNotice(problem: problem) {
                            problemAction(for: problem)
                        }
                    }
                    if conversation.isLaunching {
                        ProgressView()
                            .controlSize(.small)
                            .frame(maxWidth: .infinity)
                    }
                    Color.clear
                        .frame(height: 1)
                        .id(Self.bottomID)
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
            }
            .defaultScrollAnchor(.bottom)
            .onChange(of: conversation.transcript) { scrollToBottom(proxy) }
            .onChange(of: conversation.pendingPermissions.map(\.id)) { scrollToBottom(proxy) }
            .onChange(of: conversation.problem) { scrollToBottom(proxy) }
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        if reduceMotion {
            proxy.scrollTo(Self.bottomID, anchor: .bottom)
        } else {
            withAnimation(.snappy) { proxy.scrollTo(Self.bottomID, anchor: .bottom) }
        }
    }

    private static let bottomID = "bottom"

    @ViewBuilder
    private var emptyState: some View {
        if conversation.isLaunching {
            ProgressView {
                Text(task.worktree == nil
                    ? String(localized: "Creating the worktree, then starting Claude Code…", comment: "Shown while a task is launched for the first time.")
                    : String(localized: "Starting Claude Code…", comment: "Shown while a task's session starts."))
            }
        } else if let problem = conversation.problem {
            ContentUnavailableView {
                Label(problem.title, systemImage: "exclamationmark.triangle")
            } description: {
                Text(problem.message)
            } actions: {
                problemAction(for: problem)
            }
        } else if conversation.isRunning {
            ContentUnavailableView {
                Label(String(localized: "Claude Code Is Ready", comment: "Shown when the agent runs and no message was sent yet."), systemImage: "text.bubble")
            } description: {
                Text("Write to it below to start the task.", comment: "Shown when the agent runs and no message was sent yet.")
            }
        } else {
            ContentUnavailableView {
                Label(task.name, systemImage: "text.bubble")
            } description: {
                Text(launchExplanation)
            } actions: {
                Button(String(localized: "Launch", comment: "Starts a task's agent.")) {
                    Task { await library.launch(task.id) }
                }
                .buttonStyle(.borderedProminent)
                .disabled(library.canLaunch(task.id) == false)
            }
        }
    }

    /// A failed resume can only be fixed by a new conversation; other failures may pass.
    @ViewBuilder
    private func problemAction(for problem: TaskProblem) -> some View {
        if problem == .resumeFailed {
            Button(String(localized: "Start a New Conversation", comment: "Launches a task's agent without its previous conversation.")) {
                Task { await library.launch(task.id, newConversation: true) }
            }
            .disabled(library.canLaunch(task.id) == false)
        } else if case .launch = problem {
            Button(String(localized: "Try Again", comment: "Launches a task again after a failure.")) {
                Task { await library.launch(task.id) }
            }
            .disabled(library.canLaunch(task.id) == false)
        }
    }

    private var launchExplanation: String {
        if task.worktree != nil {
            String(localized: "The agent is not running. Launch it to go on with the task in its worktree.", comment: "Shown for a task that was launched before and whose agent is not running.")
        } else if let branch = task.branch {
            String(localized: "Launching checks out \(branch) in a worktree of its own, then starts Claude Code there.", comment: "Shown for a task that was never launched. The argument is the branch.")
        } else {
            String(localized: "Launching starts Claude Code for this task.", comment: "Shown for a task without branch that was never launched.")
        }
    }
}

/// The agent's question, while the task waits for the user's answer.
private struct QuestionCard: View {
    let question: String
    let since: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                AgentStateBadge(state: .waiting)
                TimelineView(.periodic(from: since, by: 60)) { context in
                    Text(ElapsedTime(from: since, to: context.date).text)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            Text(question)
                .font(.title3.weight(.semibold))
                .textSelection(.enabled)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.stateWaitBackground), in: .rect(cornerRadius: 10))
        .overlay {
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color(.stateWait), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A problem with the conversation, below its last message, with what can be done about it.
private struct ProblemNotice<Action: View>: View {
    let problem: TaskProblem
    @ViewBuilder let action: Action

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(problem.title)
                    .fontWeight(.semibold)
                Text(problem.message)
                    .textSelection(.enabled)
                action
                    .foregroundStyle(.primary)
                    .padding(.top, 6)
            }
        } icon: {
            Image(systemName: "exclamationmark.triangle")
        }
        .foregroundStyle(Color(.stateErrorText))
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.stateErrorBackground), in: .rect(cornerRadius: 10))
    }
}
