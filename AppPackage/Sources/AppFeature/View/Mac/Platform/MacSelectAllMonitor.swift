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
    var canCopySelection: @MainActor () -> Bool = { false }
    var onCopySelection: @MainActor () -> Void = {}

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

    static func shouldInterceptCopySelection(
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
        return charactersIgnoringModifiers?.lowercased() == "c"
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            canSelectAll: canSelectAll,
            onSelectAll: onSelectAll,
            canCopySelection: canCopySelection,
            onCopySelection: onCopySelection
        )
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
        coordinator.canCopySelection = canCopySelection
        coordinator.onCopySelection = onCopySelection
        coordinator.attach(to: nsView.window)
    }

    static func dismantleNSView(_ nsView: MonitorNSView, coordinator: Coordinator) {
        coordinator.detach()
    }

    @MainActor
    final class Coordinator {
        var canSelectAll: Bool
        var onSelectAll: @MainActor () -> Void
        var canCopySelection: @MainActor () -> Bool
        var onCopySelection: @MainActor () -> Void
        private weak var observedWindow: NSWindow?
        private var monitor: Any?

        init(
            canSelectAll: Bool,
            onSelectAll: @escaping @MainActor () -> Void,
            canCopySelection: @escaping @MainActor () -> Bool,
            onCopySelection: @escaping @MainActor () -> Void
        ) {
            self.canSelectAll = canSelectAll
            self.onSelectAll = onSelectAll
            self.canCopySelection = canCopySelection
            self.onCopySelection = onCopySelection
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
            let isKeyWindow = NSApp.keyWindow === window
            let hasAttachedSheet = window.attachedSheet != nil
            let isEditingText = window.firstResponder is NSText

            if MacSelectAllMonitor.shouldInterceptSelectAll(
                charactersIgnoringModifiers: event.charactersIgnoringModifiers,
                modifierFlags: event.modifierFlags,
                context: .init(
                    isKeyWindow: isKeyWindow,
                    hasAttachedSheet: hasAttachedSheet,
                    isEditingText: isEditingText,
                    canSelectAll: canSelectAll
                )
            ) {
                onSelectAll()
                return nil
            }

            if MacSelectAllMonitor.shouldInterceptCopySelection(
                charactersIgnoringModifiers: event.charactersIgnoringModifiers,
                modifierFlags: event.modifierFlags,
                context: .init(
                    isKeyWindow: isKeyWindow,
                    hasAttachedSheet: hasAttachedSheet,
                    isEditingText: isEditingText,
                    canSelectAll: canCopySelection()
                )
            ) {
                onCopySelection()
                return nil
            }

            return event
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
