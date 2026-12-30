#if os(macOS)
import AppKit
import SwiftUI

struct MacSelectAllMonitor: NSViewRepresentable {
    struct InterceptionContext: Equatable, Sendable {
        let isKeyWindow: Bool
        let hasAttachedSheet: Bool
        let isEditingText: Bool
        let canSelectAll: Bool
    }

    let canSelectAll: Bool
    let onSelectAll: @MainActor () -> Void

    static func shouldInterceptSelectAll(
        charactersIgnoringModifiers: String?,
        modifierFlags: NSEvent.ModifierFlags,
        context: InterceptionContext
    ) -> Bool {
        guard context.canSelectAll, context.isKeyWindow, !context.hasAttachedSheet, !context.isEditingText else {
            return false
        }
        let relevantFlags = modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard relevantFlags == .command else {
            return false
        }
        return charactersIgnoringModifiers?.lowercased() == "a"
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(canSelectAll: canSelectAll, onSelectAll: onSelectAll)
    }

    func makeNSView(context: Context) -> MonitorNSView {
        let view = MonitorNSView()
        let coordinator = context.coordinator
        view.onWindowDidChange = { window in
            coordinator.attach(to: window)
        }
        return view
    }

    func updateNSView(_ nsView: MonitorNSView, context: Context) {
        let coordinator = context.coordinator
        coordinator.canSelectAll = canSelectAll
        coordinator.onSelectAll = onSelectAll
        coordinator.attach(to: nsView.window)
    }

    static func dismantleNSView(_ nsView: MonitorNSView, coordinator: Coordinator) {
        coordinator.detach()
    }

    @MainActor
    final class Coordinator {
        var canSelectAll: Bool
        var onSelectAll: @MainActor () -> Void
        private weak var observedWindow: NSWindow?
        private var monitor: Any?

        init(canSelectAll: Bool, onSelectAll: @escaping @MainActor () -> Void) {
            self.canSelectAll = canSelectAll
            self.onSelectAll = onSelectAll
        }

        func attach(to window: NSWindow?) {
            observedWindow = window
            if window != nil {
                installMonitorIfNeeded()
            } else {
                removeMonitor()
            }
        }

        func detach() {
            observedWindow = nil
            removeMonitor()
        }

        private func installMonitorIfNeeded() {
            guard monitor == nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self else { return event }
                return self.handleKeyDown(event)
            }
        }

        private func removeMonitor() {
            if let monitor {
                NSEvent.removeMonitor(monitor)
                self.monitor = nil
            }
        }

        private func handleKeyDown(_ event: NSEvent) -> NSEvent? {
            guard let window = observedWindow else { return event }
            let shouldIntercept = MacSelectAllMonitor.shouldInterceptSelectAll(
                charactersIgnoringModifiers: event.charactersIgnoringModifiers,
                modifierFlags: event.modifierFlags,
                context: .init(
                    isKeyWindow: NSApp.keyWindow === window,
                    hasAttachedSheet: window.attachedSheet != nil,
                    isEditingText: window.firstResponder is NSText,
                    canSelectAll: canSelectAll
                )
            )
            guard shouldIntercept else { return event }
            onSelectAll()
            return nil
        }
    }

    final class MonitorNSView: NSView {
        var onWindowDidChange: (@MainActor (NSWindow?) -> Void)?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            onWindowDidChange?(window)
        }
    }
}
#endif
