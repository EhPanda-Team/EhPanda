#if os(macOS)
import AppKit
import SwiftUI

/// Configures a standalone macOS Reader window so content extends edge-to-edge under the transparent
/// titlebar, and implements borderless full-display fullscreen (expanding into the menu bar and notch
/// area) without mutating `window.toolbar` behind SwiftUI's KVO observers.
struct MacReaderWindowConfigurator: NSViewRepresentable {
    let onFullScreenChange: @MainActor (Bool) -> Void
    let onExitFullScreenHandlerChange: @MainActor ((@MainActor () -> Void)?) -> Void

    static func configure(_ window: NSWindow) {
        window.styleMask.insert(.fullSizeContentView)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = false
        window.collectionBehavior.remove(.fullScreenPrimary)
        window.collectionBehavior.insert(.fullScreenNone)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            onFullScreenChange: onFullScreenChange,
            onExitFullScreenHandlerChange: onExitFullScreenHandlerChange
        )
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
        coordinator.onExitFullScreenHandlerChange = onExitFullScreenHandlerChange
        coordinator.attach(to: nsView.window)
    }

    static func dismantleNSView(_ nsView: ConfiguratorNSView, coordinator: Coordinator) {
        coordinator.detach()
    }

    @MainActor
    final class Coordinator: NSObject {
        private struct WindowedSnapshot {
            let frame: NSRect
            let styleMask: NSWindow.StyleMask
            let hasShadow: Bool
        }

        var onFullScreenChange: @MainActor (Bool) -> Void
        var onExitFullScreenHandlerChange: @MainActor ((@MainActor () -> Void)?) -> Void
        private(set) var isBorderlessFullScreen = false

        private weak var observedWindow: NSWindow?
        private var windowedSnapshot: WindowedSnapshot?
        private var observers = [any NSObjectProtocol]()
        private var lastReportedFullScreen: Bool?
        private var isTransitioningStyleMask = false
        private weak var originalZoomTarget: AnyObject?
        private var originalZoomAction: Selector?
        private var didCaptureOriginalZoomHandler = false

        init(
            onFullScreenChange: @escaping @MainActor (Bool) -> Void,
            onExitFullScreenHandlerChange: @escaping @MainActor ((@MainActor () -> Void)?) -> Void
        ) {
            self.onFullScreenChange = onFullScreenChange
            self.onExitFullScreenHandlerChange = onExitFullScreenHandlerChange
        }

        func attach(to window: NSWindow?) {
            guard !isTransitioningStyleMask else { return }
            guard let window else {
                detach()
                return
            }
            let isNewWindow = observedWindow !== window
            if isNewWindow {
                detachFromObservedWindow()
                observedWindow = window
                installObservers(for: window)
                MacReaderFullScreenController.shared.register(self, for: window)
                onExitFullScreenHandlerChange { [weak self] in
                    self?.exitBorderlessFullScreen()
                }
            }
            if !isBorderlessFullScreen {
                MacReaderWindowConfigurator.configure(window)
                installZoomButtonHook(for: window)
            }
            MacReaderFullScreenController.shared.installMenuHookIfNeeded()
            reportFullScreen(isBorderlessFullScreen)
            if isNewWindow {
                Task { @MainActor [weak self, weak window] in
                    await Task.yield()
                    guard let self, let window, self.observedWindow === window else { return }
                    if !self.isBorderlessFullScreen {
                        MacReaderWindowConfigurator.configure(window)
                        self.installZoomButtonHook(for: window)
                    }
                    MacReaderFullScreenController.shared.installMenuHookIfNeeded()
                    self.reportFullScreen(self.isBorderlessFullScreen)
                }
            }
        }

        func detach() {
            detachFromObservedWindow()
            onExitFullScreenHandlerChange(nil)
            lastReportedFullScreen = nil
        }

        func toggleBorderlessFullScreen() {
            if isBorderlessFullScreen {
                exitBorderlessFullScreen()
            } else {
                enterBorderlessFullScreen()
            }
        }

        func enterBorderlessFullScreen(targetFrame overrideFrame: NSRect? = nil) {
            guard !isBorderlessFullScreen, let window = observedWindow else { return }
            let targetFrame = overrideFrame ?? (window.screen ?? NSScreen.main)?.frame ?? window.frame
            windowedSnapshot = WindowedSnapshot(
                frame: window.frame,
                styleMask: window.styleMask,
                hasShadow: window.hasShadow
            )
            isBorderlessFullScreen = true
            MacReaderFullScreenController.shared.updatePresentationOptions(
                isFullScreenKeyWindow: window.isKeyWindow || NSApp?.isActive == true
            )

            var borderlessMask = window.styleMask
            borderlessMask.remove([.titled, .closable, .miniaturizable])
            borderlessMask.insert(.resizable)
            isTransitioningStyleMask = true
            window.styleMask = borderlessMask
            isTransitioningStyleMask = false
            window.hasShadow = false
            window.setFrame(targetFrame, display: true, animate: false)
            if NSApp?.isActive == true {
                window.makeKeyAndOrderFront(nil)
            }
            reportFullScreen(true)
        }

        func exitBorderlessFullScreen() {
            guard isBorderlessFullScreen, let window = observedWindow else { return }
            isBorderlessFullScreen = false
            MacReaderFullScreenController.shared.updatePresentationOptions(isFullScreenKeyWindow: false)

            if let snapshot = windowedSnapshot {
                isTransitioningStyleMask = true
                window.styleMask = snapshot.styleMask
                isTransitioningStyleMask = false
                window.hasShadow = snapshot.hasShadow
                MacReaderWindowConfigurator.configure(window)
                installZoomButtonHook(for: window)
                window.setFrame(snapshot.frame, display: true, animate: false)
            } else {
                MacReaderWindowConfigurator.configure(window)
                installZoomButtonHook(for: window)
            }
            windowedSnapshot = nil
            reportFullScreen(false)

            Task { @MainActor [weak self, weak window] in
                await Task.yield()
                guard let self, let window, self.observedWindow === window, !self.isBorderlessFullScreen else {
                    return
                }
                MacReaderWindowConfigurator.configure(window)
                self.installZoomButtonHook(for: window)
            }
        }

        @objc
        private func handleZoomButton(_ sender: Any?) {
            guard let window = observedWindow else { return }
            if NSApp?.currentEvent?.modifierFlags.contains(.option) == true {
                window.performZoom(sender)
                return
            }
            toggleBorderlessFullScreen()
        }

        private func detachFromObservedWindow() {
            if isBorderlessFullScreen {
                exitBorderlessFullScreen()
            }
            if let window = observedWindow {
                restoreZoomButtonHook(for: window)
                MacReaderFullScreenController.shared.unregister(for: window)
            }
            removeObservers()
            observedWindow = nil
            windowedSnapshot = nil
        }

        private func installZoomButtonHook(for window: NSWindow) {
            guard let zoomButton = window.standardWindowButton(.zoomButton) else { return }
            if !didCaptureOriginalZoomHandler, zoomButton.target !== self {
                originalZoomTarget = zoomButton.target
                originalZoomAction = zoomButton.action
                didCaptureOriginalZoomHandler = true
            }
            zoomButton.target = self
            zoomButton.action = #selector(handleZoomButton(_:))
        }

        private func restoreZoomButtonHook(for window: NSWindow) {
            guard didCaptureOriginalZoomHandler,
                  let zoomButton = window.standardWindowButton(.zoomButton),
                  zoomButton.target === self
            else {
                didCaptureOriginalZoomHandler = false
                originalZoomTarget = nil
                originalZoomAction = nil
                return
            }
            zoomButton.target = originalZoomTarget
            zoomButton.action = originalZoomAction
            didCaptureOriginalZoomHandler = false
            originalZoomTarget = nil
            originalZoomAction = nil
        }

        private func installObservers(for window: NSWindow) {
            let center = NotificationCenter.default

            let becomeKey = center.addObserver(
                forName: NSWindow.didBecomeKeyNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    guard let self else { return }
                    MacReaderFullScreenController.shared.installMenuHookIfNeeded()
                    MacReaderFullScreenController.shared.updatePresentationOptions(
                        isFullScreenKeyWindow: self.isBorderlessFullScreen
                    )
                }
            }
            observers.append(becomeKey)

            let resignKey = center.addObserver(
                forName: NSWindow.didResignKeyNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    guard let self, self.isBorderlessFullScreen else { return }
                    MacReaderFullScreenController.shared.updatePresentationOptions(isFullScreenKeyWindow: false)
                }
            }
            observers.append(resignKey)

            let willClose = center.addObserver(
                forName: NSWindow.willCloseNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    guard let self else { return }
                    if self.isBorderlessFullScreen {
                        self.isBorderlessFullScreen = false
                        self.windowedSnapshot = nil
                        MacReaderFullScreenController.shared.updatePresentationOptions(isFullScreenKeyWindow: false)
                    }
                }
            }
            observers.append(willClose)

            let screenChanged = center.addObserver(
                forName: NSApplication.didChangeScreenParametersNotification,
                object: nil,
                queue: .main
            ) { [weak self, weak window] _ in
                Task { @MainActor in
                    guard let self,
                          let window,
                          self.isBorderlessFullScreen,
                          let screenFrame = (window.screen ?? NSScreen.main)?.frame
                    else {
                        return
                    }
                    window.setFrame(screenFrame, display: true, animate: false)
                }
            }
            observers.append(screenChanged)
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

@MainActor
private final class MacReaderFullScreenController: NSObject, NSMenuItemValidation {
    static let shared = MacReaderFullScreenController()

    private struct WeakCoordinator {
        weak var coordinator: MacReaderWindowConfigurator.Coordinator?
    }

    private var coordinators = [ObjectIdentifier: WeakCoordinator]()
    private weak var hookedMenuItem: NSMenuItem?
    private var baselinePresentationOptions: NSApplication.PresentationOptions?

    private var enterFullScreenTitle: String {
        Bundle(for: NSWindow.self).localizedString(
            forKey: "Enter Full Screen",
            value: "Enter Full Screen",
            table: "MenuCommands"
        )
    }

    private var exitFullScreenTitle: String {
        Bundle(for: NSWindow.self).localizedString(
            forKey: "Exit Full Screen",
            value: "Exit Full Screen",
            table: "MenuCommands"
        )
    }

    func register(_ coordinator: MacReaderWindowConfigurator.Coordinator, for window: NSWindow) {
        coordinators[ObjectIdentifier(window)] = WeakCoordinator(coordinator: coordinator)
        pruneDeadCoordinators()
    }

    func unregister(for window: NSWindow) {
        coordinators.removeValue(forKey: ObjectIdentifier(window))
        pruneDeadCoordinators()
    }

    func updatePresentationOptions(isFullScreenKeyWindow: Bool) {
        guard let app = NSApp else { return }
        if isFullScreenKeyWindow {
            if baselinePresentationOptions == nil {
                baselinePresentationOptions = app.presentationOptions
            }
            var options = baselinePresentationOptions ?? []
            options.insert(.autoHideMenuBar)
            options.insert(.autoHideDock)
            app.presentationOptions = options
        } else if let baseline = baselinePresentationOptions {
            app.presentationOptions = baseline
            baselinePresentationOptions = nil
        }
    }

    func installMenuHookIfNeeded() {
        guard let mainMenu = NSApp?.mainMenu else { return }
        if let hookedMenuItem, hookedMenuItem.target === self {
            return
        }
        guard let item = findToggleFullScreenItem(in: mainMenu) else { return }
        item.target = self
        item.action = #selector(handleToggleFullScreenMenuItem(_:))
        hookedMenuItem = item
    }

    @objc
    private func handleToggleFullScreenMenuItem(_ sender: Any?) {
        guard let keyWindow = NSApp?.keyWindow else { return }
        if let coordinator = coordinator(for: keyWindow) {
            coordinator.toggleBorderlessFullScreen()
            return
        }
        keyWindow.toggleFullScreen(sender)
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        guard let keyWindow = NSApp?.keyWindow else {
            menuItem.title = enterFullScreenTitle
            return false
        }
        if let coordinator = coordinator(for: keyWindow) {
            menuItem.title = coordinator.isBorderlessFullScreen ? exitFullScreenTitle : enterFullScreenTitle
            return true
        }
        let isNativeFullScreen = keyWindow.styleMask.contains(.fullScreen)
        menuItem.title = isNativeFullScreen ? exitFullScreenTitle : enterFullScreenTitle
        return isNativeFullScreen || keyWindow.collectionBehavior.contains(.fullScreenPrimary)
    }

    private func coordinator(for window: NSWindow) -> MacReaderWindowConfigurator.Coordinator? {
        coordinators[ObjectIdentifier(window)]?.coordinator
    }

    private func pruneDeadCoordinators() {
        coordinators = coordinators.filter({ $0.value.coordinator != nil })
    }

    private func findToggleFullScreenItem(in menu: NSMenu) -> NSMenuItem? {
        for item in menu.items {
            if item.action == #selector(NSWindow.toggleFullScreen(_:))
                || item.action == #selector(handleToggleFullScreenMenuItem(_:))
            {
                return item
            }
            if let submenu = item.submenu, let match = findToggleFullScreenItem(in: submenu) {
                return match
            }
        }
        return nil
    }
}
#endif
