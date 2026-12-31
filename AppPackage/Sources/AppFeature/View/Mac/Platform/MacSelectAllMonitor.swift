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
    /// Whether Edit > Select All reaches this page's grid wherever the focus is. See `MonitorNSView`.
    var standsInForGrid = false

    static func shouldInterceptSelectAll(
        charactersIgnoringModifiers: String?,
        modifierFlags: NSEvent.ModifierFlags,
        context: InterceptionContext
    ) -> Bool {
        guard context.canSelectAll, context.isKeyWindow, !context.hasAttachedSheet, !context.isEditingText else {
            return false
        }
        return isSelectAll(charactersIgnoringModifiers: charactersIgnoringModifiers, modifierFlags: modifierFlags)
    }

    /// Command-A while Select All is off and no text is edited. On a page whose grid takes it, it is dropped, or a
    /// backdrop that holds the focus would still take it, behind an alert for example.
    static func shouldDropSelectAll(
        charactersIgnoringModifiers: String?,
        modifierFlags: NSEvent.ModifierFlags,
        context: InterceptionContext
    ) -> Bool {
        !context.canSelectAll && !context.isEditingText
            && isSelectAll(charactersIgnoringModifiers: charactersIgnoringModifiers, modifierFlags: modifierFlags)
    }

    private static func isSelectAll(
        charactersIgnoringModifiers: String?,
        modifierFlags: NSEvent.ModifierFlags
    ) -> Bool {
        modifierFlags.intersection(.deviceIndependentFlagsMask) == .command
            && charactersIgnoringModifiers?.lowercased() == "a"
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
        let coordinator = Coordinator(
            canSelectAll: canSelectAll,
            onSelectAll: onSelectAll,
            canCopySelection: canCopySelection,
            onCopySelection: onCopySelection
        )
        coordinator.standsInForGrid = standsInForGrid
        return coordinator
    }

    func makeNSView(context: Context) -> MonitorNSView {
        let view = MonitorNSView()
        let coordinator = context.coordinator
        view.coordinator = coordinator
        coordinator.view = view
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
        coordinator.standsInForGrid = standsInForGrid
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
        var standsInForGrid = false
        weak var view: MonitorNSView?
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

            // An alert or a sheet of this window is the key window while it is up.
            let isOwnKeyWindow = isKeyWindow || (hasAttachedSheet && NSApp.keyWindow === window.attachedSheet)
            if standsInForGrid, isOwnKeyWindow, MacSelectAllMonitor.shouldDropSelectAll(
                charactersIgnoringModifiers: event.charactersIgnoringModifiers,
                modifierFlags: event.modifierFlags,
                context: .init(
                    isKeyWindow: isKeyWindow,
                    hasAttachedSheet: hasAttachedSheet,
                    isEditingText: NSApp.keyWindow?.firstResponder is NSText,
                    canSelectAll: canSelectAll
                )
            ) {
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

    /// The Edit menu sends Select All up the responder chain, which reaches a grid only while its backdrop is the
    /// first responder, and a focused sidebar takes it for itself. So on a page that asks for it, this view is the
    /// first responder while the menu bar is open. Every other command goes on to whoever had the focus, which gets it
    /// back when the menu closes. A text field keeps the focus, and with it Select All for its own text.
    final class MonitorNSView: NSView, NSUserInterfaceValidations {
        var onWindowDidChange: (@MainActor (NSWindow?) -> Void)?
        weak var coordinator: Coordinator?
        /// Held while standing in: `nextResponder` points at it without retaining it.
        private var previousResponder: NSResponder?
        private var ownNextResponder: NSResponder?
        private var isStandingIn = false

        override var acceptsFirstResponder: Bool { isStandingIn }

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewWillMove(toWindow newWindow: NSWindow?) {
            super.viewWillMove(toWindow: newWindow)
            standDown()
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            let center = NotificationCenter.default
            center.removeObserver(self)
            if window != nil {
                center.addObserver(
                    self, selector: #selector(menuDidBeginTracking),
                    name: NSMenu.didBeginTrackingNotification, object: nil
                )
                center.addObserver(
                    self, selector: #selector(menuDidEndTracking),
                    name: NSMenu.didEndTrackingNotification, object: nil
                )
            }
            onWindowDidChange?(window)
        }

        func standIn() {
            guard !isStandingIn, coordinator?.standsInForGrid == true, let window,
                  !(window.firstResponder is NSText)
            else { return }
            let previous = window.firstResponder
            isStandingIn = true
            guard window.makeFirstResponder(self) else {
                isStandingIn = false
                return
            }
            previousResponder = previous
            ownNextResponder = nextResponder
            nextResponder = previous
        }

        func standDown() {
            guard isStandingIn else { return }
            nextResponder = ownNextResponder
            if let window, window.firstResponder === self {
                // The page may have changed under the menu. A view that left the window gets nothing back.
                let isGone = previousResponder === window || (previousResponder as? NSView)?.window !== window
                window.makeFirstResponder(isGone ? nil : previousResponder)
            }
            isStandingIn = false
            previousResponder = nil
            ownNextResponder = nil
        }

        @objc override func selectAll(_ sender: Any?) {
            guard coordinator?.canSelectAll == true else { return }
            coordinator?.onSelectAll()
        }

        @objc func copy(_ sender: Any?) {
            guard canCopy else { return }
            coordinator?.onCopySelection()
        }

        func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool {
            if item.action == #selector(NSResponder.selectAll(_:)) {
                return coordinator?.canSelectAll == true
            }
            if item.action == #selector(copy(_:)) {
                return canCopy
            }
            return false
        }

        private var canCopy: Bool {
            coordinator?.canSelectAll == true && coordinator?.canCopySelection() == true
        }

        @objc private func menuDidBeginTracking(_ notification: Notification) {
            guard notification.object as? NSMenu === NSApp.mainMenu, window?.isMainWindow == true else { return }
            standIn()
        }

        @objc private func menuDidEndTracking(_ notification: Notification) {
            guard notification.object as? NSMenu === NSApp.mainMenu else { return }
            // The chosen item's action is sent before the run loop is back in its default mode.
            RunLoop.main.perform(inModes: [.default]) { [weak self] in
                MainActor.assumeIsolated { self?.standDown() }
            }
        }
    }
}
#endif
