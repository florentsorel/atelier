/// The state of one agent session, derived from its events.
public struct SessionState: Sendable, Equatable {
    public private(set) var status: SessionStatus = .starting
    public private(set) var sessionID: String?
    /// Requests in the order they arrived. The agent can ask for several tools at once.
    public private(set) var pendingPermissions: [PermissionRequest] = []
    private var interruptRequested = false
    /// Whether the user asked to end the session. Its exit is then not a failure.
    public private(set) var stopRequested = false

    public init() {}

    /// Whether the user can still answer this request. Once they asked to stop the session or
    /// the turn, the agent must not get a late approval: the turn is ending and its pending
    /// requests go with it.
    public func canAnswer(requestID: String) -> Bool {
        status.isTerminal == false
            && stopRequested == false
            && interruptRequested == false
            && pendingPermissions.contains { $0.id == requestID }
    }

    /// Whether a session launched to continue an earlier conversation failed before Claude
    /// Code reported its session. Claude Code does that when it no longer has the
    /// conversation: it answers `--resume` with an error and exits. Launching again with the
    /// same session can only fail the same way.
    public func failedToResume(resuming: Bool) -> Bool {
        guard resuming, sessionID == nil, case .failed = status else { return false }
        return true
    }

    public mutating func apply(_ event: SessionEvent) {
        guard status.isTerminal == false else { return }

        switch event {
        case .launched:
            if status == .starting {
                status = .ready
            }
        case .received(let message):
            apply(message)
        case .sentMessage:
            resumeWorkingUnlessBlocked()
        case .answeredPermission(let requestID):
            pendingPermissions.removeAll { $0.id == requestID }
            resumeWorkingUnlessBlocked()
        case .requestedInterrupt:
            if status == .working || status == .needsPermission {
                interruptRequested = true
            }
        case .requestedStop:
            stopRequested = true
        case .exited(let exitStatus):
            pendingPermissions.removeAll()
            status = exitStatus == 0 || stopRequested ? .ended : .failed(exitStatus: exitStatus)
        }
    }

    private mutating func apply(_ message: StreamMessage) {
        switch message {
        case .sessionStarted(let info):
            sessionID = info.sessionID
            if status == .starting {
                status = .ready
            }
        case .assistant, .toolResults:
            resumeWorkingUnlessBlocked()
        case .permissionRequest(let request):
            pendingPermissions.append(request)
            status = .needsPermission
        case .turnSummary(let summary):
            status = switch summary.category {
            case .blocked:
                .waitingForAnswer(question: summary.needsAction.isEmpty ? summary.detail : summary.needsAction)
            case .reviewReady, .other:
                .readyForReview(summary: summary.detail)
            }
        case .turnEnded(let result):
            endTurn(with: result)
        case .userText, .unsupportedControlRequest, .controlResponse, .ignored:
            break
        }
    }

    private mutating func endTurn(with result: TurnResult) {
        pendingPermissions.removeAll()
        if interruptRequested {
            interruptRequested = false
            status = .interrupted
            return
        }
        switch (result.outcome, status) {
        case (.success, .waitingForAnswer), (.success, .readyForReview):
            break
        case (.success, _):
            status = .readyForReview(summary: result.text ?? "")
        case (.error(let subtype), _):
            status = .turnFailed(reason: subtype)
        }
    }

    private mutating func resumeWorkingUnlessBlocked() {
        if pendingPermissions.isEmpty {
            status = .working
        }
    }
}
