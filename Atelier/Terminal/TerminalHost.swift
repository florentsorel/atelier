import AppKit
import SwiftUI

/// Shows a task's terminal view. The view belongs to the session: a host takes it from the
/// place that showed it last, docked or detached, and gives it up only if it still holds it.
struct TerminalHost: NSViewRepresentable {
    let session: TerminalSession

    func makeNSView(context: Context) -> TerminalHostView {
        TerminalHostView()
    }

    func updateNSView(_ host: TerminalHostView, context: Context) {
        host.show(session)
    }

    static func dismantleNSView(_ host: TerminalHostView, coordinator: ()) {
        host.release()
    }
}

final class TerminalHostView: NSView {
    private weak var session: TerminalSession?

    func show(_ session: TerminalSession) {
        self.session = session
        let terminal = session.view
        guard terminal.superview !== self else { return }
        terminal.frame = bounds
        terminal.autoresizingMask = [.width, .height]
        addSubview(terminal)
        session.hostDidMove(to: window)
    }

    func release() {
        guard let terminal = session?.view, terminal.superview === self else { return }
        terminal.removeFromSuperview()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let session, session.view.superview === self else { return }
        session.hostDidMove(to: window)
    }
}
