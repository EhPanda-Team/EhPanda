#if os(macOS)
import AppKit
import SwiftUI

/// Configures a standalone macOS Reader window so content extends edge-to-edge under the transparent
/// titlebar and into the full-screen menu bar/notch area without an `NSToolbar` (eliminating
/// AppKit's opaque `NSToolbarFullScreenWindow` backdrop), while tracking full-screen transitions.
struct MacReaderWindowConfigurator: NSViewRepresentable {
    let onFullScreenChange: @MainActor (Bool) -> Void

    static func configure(_ window: NSWindow) {
        window.styleMask.insert(.fullSizeContentView)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = false
        if window.toolbar != nil {
            window.toolbar = nil
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onFullScreenChange: onFullScreenChange)
    }

    func makeNSView(context: Context) -> ConfiguratorNSView {
        let view = ConfiguratorNSView()
        let coordinator = context.coordinator
        view.onWindowDidChange = { window in
            coordinator.attach(to: window)
        }
        return view
    }

    func updateNSView(_ nsView: ConfiguratorNSView, context: Context) {
        let coordinator = context.coordinator
        coordinator.onFullScreenChange = onFullScreenChange
        coordinator.attach(to: nsView.window)
    }

    static func dismantleNSView(_ nsView: ConfiguratorNSView, coordinator: Coordinator) {
        coordinator.detach()
    }

    @MainActor
    final class Coordinator {
        var onFullScreenChange: @MainActor (Bool) -> Void
        private weak var observedWindow: NSWindow?
        private var observers = [any NSObjectProtocol]()
        private var lastReportedFullScreen: Bool?

        init(onFullScreenChange: @escaping @MainActor (Bool) -> Void) {
            self.onFullScreenChange = onFullScreenChange
        }

        func attach(to window: NSWindow?) {
            guard let window else {
                detach()
                return
            }
            let isNewWindow = observedWindow !== window
            if isNewWindow {
                removeObservers()
                observedWindow = window
                installObservers(for: window)
            }
            MacReaderWindowConfigurator.configure(window)
            reportFullScreen(window.styleMask.contains(.fullScreen))
            if isNewWindow {
                Task { @MainActor [weak self, weak window] in
                    await Task.yield()
                    guard let self, let window, self.observedWindow === window else { return }
                    MacReaderWindowConfigurator.configure(window)
                    self.reportFullScreen(window.styleMask.contains(.fullScreen))
                }
            }
        }

        func detach() {
            removeObservers()
            observedWindow = nil
            lastReportedFullScreen = nil
        }

        private func installObservers(for window: NSWindow) {
            let center = NotificationCenter.default
            let enterNames: [Notification.Name] = [
                NSWindow.willEnterFullScreenNotification,
                NSWindow.didEnterFullScreenNotification
            ]
            let exitNames: [Notification.Name] = [
                NSWindow.willExitFullScreenNotification,
                NSWindow.didExitFullScreenNotification
            ]
            for name in enterNames {
                let token = center.addObserver(
                    forName: name,
                    object: window,
                    queue: .main
                ) { [weak self, weak window] _ in
                    Task { @MainActor in
                        guard let self, let window else { return }
                        MacReaderWindowConfigurator.configure(window)
                        self.reportFullScreen(true)
                    }
                }
                observers.append(token)
            }
            for name in exitNames {
                let token = center.addObserver(
                    forName: name,
                    object: window,
                    queue: .main
                ) { [weak self, weak window] _ in
                    Task { @MainActor in
                        guard let self, let window else { return }
                        MacReaderWindowConfigurator.configure(window)
                        self.reportFullScreen(false)
                    }
                }
                observers.append(token)
            }
        }

        private func removeObservers() {
            let center = NotificationCenter.default
            for token in observers {
                center.removeObserver(token)
            }
            observers.removeAll()
        }

        private func reportFullScreen(_ isFullScreen: Bool) {
            guard lastReportedFullScreen != isFullScreen else { return }
            lastReportedFullScreen = isFullScreen
            onFullScreenChange(isFullScreen)
        }
    }

    final class ConfiguratorNSView: NSView {
        var onWindowDidChange: (@MainActor (NSWindow?) -> Void)?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            onWindowDidChange?(window)
        }
    }
}
#endif
