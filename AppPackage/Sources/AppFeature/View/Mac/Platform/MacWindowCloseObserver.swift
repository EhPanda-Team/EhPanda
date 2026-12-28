#if os(macOS)
import AppKit
import SwiftUI

struct MacWindowCloseObserver: NSViewRepresentable {
    let onWillClose: @MainActor () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onWillClose: onWillClose)
    }

    func makeNSView(context: Context) -> WindowObserverNSView {
        let view = WindowObserverNSView()
        let coordinator = context.coordinator
        view.onWindowDidChange = { window in
            coordinator.attach(to: window)
        }
        return view
    }

    func updateNSView(_ nsView: WindowObserverNSView, context: Context) {
        context.coordinator.onWillClose = onWillClose
        context.coordinator.attach(to: nsView.window)
    }

    static func dismantleNSView(_ nsView: WindowObserverNSView, coordinator: Coordinator) {
        coordinator.detach()
    }

    @MainActor
    final class Coordinator {
        var onWillClose: @MainActor () -> Void
        private weak var observedWindow: NSWindow?
        private var token: (any NSObjectProtocol)?

        init(onWillClose: @MainActor @escaping () -> Void) {
            self.onWillClose = onWillClose
        }

        func attach(to window: NSWindow?) {
            guard observedWindow !== window else { return }
            detach()
            guard let window else { return }
            observedWindow = window
            let handler = onWillClose
            token = NotificationCenter.default.addObserver(
                forName: NSWindow.willCloseNotification,
                object: window,
                queue: .main
            ) { _ in
                MainActor.assumeIsolated {
                    handler()
                }
            }
        }

        func detach() {
            if let token {
                NotificationCenter.default.removeObserver(token)
                self.token = nil
            }
            observedWindow = nil
        }
    }
}

final class WindowObserverNSView: NSView {
    var onWindowDidChange: (@MainActor (NSWindow?) -> Void)?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        onWindowDidChange?(window)
    }
}
#endif
