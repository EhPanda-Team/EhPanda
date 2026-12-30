#if os(macOS)
import AppKit
import SwiftUI

/// Configures a standalone macOS Reader window so content extends edge-to-edge under the transparent
/// titlebar, and implements borderless full-display fullscreen (expanding into the menu bar and notch
/// area) without mutating `window.toolbar` behind SwiftUI's KVO observers.
struct MacReaderWindowConfigurator: NSViewRepresentable {
    let onFullScreenChange: @MainActor (Bool, CGFloat) -> Void
    let onExitFullScreenHandlerChange: @MainActor ((@MainActor () -> Void)?) -> Void
    let canEscapeExitFullScreen: @MainActor () -> Bool

    static func fullScreenTopClearance(for screen: NSScreen?) -> CGFloat {
        let safeTop = screen?.safeAreaInsets.top ?? 0
        let menuBarBand: CGFloat
        if let screen {
            menuBarBand = max(0, screen.frame.maxY - screen.visibleFrame.maxY)
        } else {
            menuBarBand = 0
        }
        return max(safeTop, menuBarBand, NSStatusBar.system.thickness)
    }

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
            onExitFullScreenHandlerChange: onExitFullScreenHandlerChange,
            canEscapeExitFullScreen: canEscapeExitFullScreen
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
        coordinator.canEscapeExitFullScreen = canEscapeExitFullScreen
        coordinator.attach(to: nsView.window)
    }

    static func dismantleNSView(_ nsView: ConfiguratorNSView, coordinator: Coordinator) {
        coordinator.detach()
    }

    @MainActor
    final class Coordinator: NSObject {
        private struct WindowedSnapshot {
            let frame: NSRect
            let movedViewController: NSViewController?
            let movedContentView: NSView?
        }

        var onFullScreenChange: @MainActor (Bool, CGFloat) -> Void
        var onExitFullScreenHandlerChange: @MainActor ((@MainActor () -> Void)?) -> Void
        var canEscapeExitFullScreen: @MainActor () -> Bool
        private(set) var isBorderlessFullScreen = false

        private weak var hostWindow: NSWindow?
        private var fullScreenWindow: MacReaderFullScreenWindow?
        private var windowedSnapshot: WindowedSnapshot?
        private var observers = [any NSObjectProtocol]()
        private var escapeKeyMonitor: Any?
        private var lastReportedFullScreen: Bool?
        private var lastReportedTopClearance: CGFloat?
        private var isTransitioningWindow = false
        private weak var originalZoomTarget: AnyObject?
        private var originalZoomAction: Selector?
        private var didCaptureOriginalZoomHandler = false

        var activeWindow: NSWindow? {
            fullScreenWindow ?? hostWindow
        }

        init(
            onFullScreenChange: @escaping @MainActor (Bool, CGFloat) -> Void,
            onExitFullScreenHandlerChange: @escaping @MainActor ((@MainActor () -> Void)?) -> Void,
            canEscapeExitFullScreen: @escaping @MainActor () -> Bool = { true }
        ) {
            self.onFullScreenChange = onFullScreenChange
            self.onExitFullScreenHandlerChange = onExitFullScreenHandlerChange
            self.canEscapeExitFullScreen = canEscapeExitFullScreen
        }

        func attach(to window: NSWindow?) {
            guard !isTransitioningWindow else { return }
            guard let window else {
                if !isBorderlessFullScreen {
                    detach()
                }
                return
            }
            if let fullScreenWindow, window === fullScreenWindow {
                return
            }
            let isNewWindow = hostWindow !== window
            if isNewWindow {
                detachFromObservedWindow()
                hostWindow = window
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
            reportFullScreen(
                isBorderlessFullScreen,
                topClearance: isBorderlessFullScreen
                    ? MacReaderWindowConfigurator.fullScreenTopClearance(for: window.screen ?? NSScreen.main)
                    : 0
            )
            if isNewWindow {
                Task { @MainActor [weak self, weak window] in
                    await Task.yield()
                    guard let self, let window, self.hostWindow === window else { return }
                    if !self.isBorderlessFullScreen {
                        MacReaderWindowConfigurator.configure(window)
                        self.installZoomButtonHook(for: window)
                    }
                    MacReaderFullScreenController.shared.installMenuHookIfNeeded()
                    self.reportFullScreen(
                        self.isBorderlessFullScreen,
                        topClearance: self.isBorderlessFullScreen
                            ? MacReaderWindowConfigurator.fullScreenTopClearance(for: window.screen ?? NSScreen.main)
                            : 0
                    )
                }
            }
        }

        func detach() {
            detachFromObservedWindow()
            onExitFullScreenHandlerChange(nil)
            lastReportedFullScreen = nil
            lastReportedTopClearance = nil
        }

        func toggleBorderlessFullScreen() {
            if isBorderlessFullScreen {
                exitBorderlessFullScreen()
            } else {
                enterBorderlessFullScreen()
            }
        }

        func enterBorderlessFullScreen(targetFrame overrideFrame: NSRect? = nil) {
            guard !isBorderlessFullScreen, let hostWindow else { return }
            let targetScreen = hostWindow.screen ?? NSScreen.main
            let targetFrame = overrideFrame ?? targetScreen?.frame ?? hostWindow.frame
            let topClearance = MacReaderWindowConfigurator.fullScreenTopClearance(for: targetScreen)

            let fsWindow = MacReaderFullScreenWindow(
                contentRect: targetFrame,
                styleMask: [.borderless, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            fsWindow.isReleasedWhenClosed = false
            fsWindow.hasShadow = false
            fsWindow.backgroundColor = hostWindow.backgroundColor
            fsWindow.title = hostWindow.title
            fsWindow.collectionBehavior = [.fullScreenNone]

            isTransitioningWindow = true
            let movedVC = hostWindow.contentViewController
            let movedView: NSView?
            if let movedVC {
                hostWindow.contentViewController = nil
                fsWindow.contentViewController = movedVC
                movedView = nil
            } else if let contentView = hostWindow.contentView {
                hostWindow.contentView = NSView(frame: hostWindow.contentRect(forFrameRect: hostWindow.frame))
                fsWindow.contentView = contentView
                movedView = contentView
            } else {
                movedView = nil
            }
            fsWindow.setFrame(targetFrame, display: true, animate: false)
            isTransitioningWindow = false

            windowedSnapshot = WindowedSnapshot(
                frame: hostWindow.frame,
                movedViewController: movedVC,
                movedContentView: movedView
            )
            fullScreenWindow = fsWindow
            isBorderlessFullScreen = true

            MacReaderFullScreenController.shared.register(self, for: fsWindow)
            installObservers(for: fsWindow)
            installEscapeKeyMonitor()

            hostWindow.orderOut(nil)
            if NSApp?.isActive == true {
                fsWindow.makeKeyAndOrderFront(nil)
                fsWindow.makeFirstResponder(fsWindow.contentView)
            } else if overrideFrame == nil {
                fsWindow.orderBack(nil)
            }
            MacReaderFullScreenController.shared.updatePresentationOptions(
                isFullScreenKeyWindow: fsWindow.isKeyWindow || NSApp?.isActive == true
            )
            reportFullScreen(true, topClearance: topClearance)
        }

        func exitBorderlessFullScreen() {
            guard isBorderlessFullScreen, let hostWindow else { return }
            isBorderlessFullScreen = false
            removeEscapeKeyMonitor()
            MacReaderFullScreenController.shared.updatePresentationOptions(isFullScreenKeyWindow: false)

            let fsWindow = fullScreenWindow
            let snapshot = windowedSnapshot
            fullScreenWindow = nil
            windowedSnapshot = nil

            isTransitioningWindow = true
            if let fsWindow {
                MacReaderFullScreenController.shared.unregister(for: fsWindow)
                if let movedVC = snapshot?.movedViewController {
                    fsWindow.contentViewController = nil
                    hostWindow.contentViewController = movedVC
                } else if let movedView = snapshot?.movedContentView {
                    fsWindow.contentView = nil
                    hostWindow.contentView = movedView
                }
                fsWindow.orderOut(nil)
            }
            MacReaderWindowConfigurator.configure(hostWindow)
            installZoomButtonHook(for: hostWindow)
            if let frame = snapshot?.frame {
                hostWindow.setFrame(frame, display: true, animate: false)
            }
            isTransitioningWindow = false

            removeObservers()
            installObservers(for: hostWindow)

            if NSApp?.isActive == true {
                hostWindow.makeKeyAndOrderFront(nil)
                hostWindow.makeFirstResponder(hostWindow.contentView)
            } else if fsWindow?.isVisible == true {
                hostWindow.orderBack(nil)
            }
            reportFullScreen(false, topClearance: 0)

            Task { @MainActor [weak self, weak hostWindow] in
                await Task.yield()
                guard let self, let hostWindow, self.hostWindow === hostWindow, !self.isBorderlessFullScreen else {
                    return
                }
                MacReaderWindowConfigurator.configure(hostWindow)
                self.installZoomButtonHook(for: hostWindow)
            }
        }

        @objc
        private func handleZoomButton(_ sender: Any?) {
            guard let hostWindow else { return }
            if NSApp?.currentEvent?.modifierFlags.contains(.option) == true {
                hostWindow.performZoom(sender)
                return
            }
            toggleBorderlessFullScreen()
        }

        private func detachFromObservedWindow() {
            if isBorderlessFullScreen {
                exitBorderlessFullScreen()
            }
            removeEscapeKeyMonitor()
            if let fsWindow = fullScreenWindow {
                MacReaderFullScreenController.shared.unregister(for: fsWindow)
                fsWindow.orderOut(nil)
                fullScreenWindow = nil
            }
            if let hostWindow {
                restoreZoomButtonHook(for: hostWindow)
                MacReaderFullScreenController.shared.unregister(for: hostWindow)
            }
            removeObservers()
            hostWindow = nil
            windowedSnapshot = nil
        }

        private func installEscapeKeyMonitor() {
            guard escapeKeyMonitor == nil else { return }
            escapeKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self,
                      self.isBorderlessFullScreen,
                      let fsWindow = self.fullScreenWindow,
                      event.window === fsWindow,
                      event.keyCode == 53,
                      event.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty,
                      fsWindow.attachedSheet == nil,
                      self.canEscapeExitFullScreen()
                else {
                    return event
                }
                self.exitBorderlessFullScreen()
                return nil
            }
        }

        private func removeEscapeKeyMonitor() {
            if let escapeKeyMonitor {
                NSEvent.removeMonitor(escapeKeyMonitor)
                self.escapeKeyMonitor = nil
            }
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
            ) { [weak self, weak window] _ in
                Task { @MainActor in
                    guard let self else { return }
                    if self.isBorderlessFullScreen, window === self.fullScreenWindow {
                        let host = self.hostWindow
                        self.exitBorderlessFullScreen()
                        host?.close()
                    }
                }
            }
            observers.append(willClose)

            let screenChanged = center.addObserver(
                forName: NSApplication.didChangeScreenParametersNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    guard let self,
                          self.isBorderlessFullScreen,
                          let fsWindow = self.fullScreenWindow,
                          let targetScreen = fsWindow.screen ?? NSScreen.main
                    else {
                        return
                    }
                    fsWindow.setFrame(targetScreen.frame, display: true, animate: false)
                    self.reportFullScreen(
                        true,
                        topClearance: MacReaderWindowConfigurator.fullScreenTopClearance(for: targetScreen)
                    )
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

        private func reportFullScreen(_ isFullScreen: Bool, topClearance: CGFloat) {
            guard lastReportedFullScreen != isFullScreen || lastReportedTopClearance != topClearance else {
                return
            }
            lastReportedFullScreen = isFullScreen
            lastReportedTopClearance = topClearance
            onFullScreenChange(isFullScreen, topClearance)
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
private final class MacReaderFullScreenWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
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

/// Hosts native AppKit traffic-light buttons inside a borderless full-display fullscreen Reader
/// window so Close and Exit Full Screen remain accessible alongside the top controls.
struct MacReaderTrafficLightsView: NSViewRepresentable {
    let onClose: () -> Void
    let onExitFullScreen: () -> Void

    static let groupSize = CGSize(width: 54, height: 14)

    func makeCoordinator() -> Coordinator {
        Coordinator(onClose: onClose, onExitFullScreen: onExitFullScreen)
    }

    func makeNSView(context: Context) -> TrafficLightsContainerView {
        let view = TrafficLightsContainerView(coordinator: context.coordinator)
        return view
    }

    func updateNSView(_ nsView: TrafficLightsContainerView, context: Context) {
        context.coordinator.onClose = onClose
        context.coordinator.onExitFullScreen = onExitFullScreen
        nsView.refreshAppearance()
    }

    @MainActor
    final class Coordinator: NSObject {
        var onClose: () -> Void
        var onExitFullScreen: () -> Void

        init(
            onClose: @escaping () -> Void,
            onExitFullScreen: @escaping () -> Void
        ) {
            self.onClose = onClose
            self.onExitFullScreen = onExitFullScreen
        }

        @objc
        func handleClose(_ sender: Any?) {
            onClose()
        }

        @objc
        func handleZoom(_ sender: Any?) {
            onExitFullScreen()
        }
    }

    final class TrafficLightsContainerView: NSView {
        let closeButton: NSButton?
        let miniaturizeButton: NSButton?
        let zoomButton: NSButton?
        private var trackingArea: NSTrackingArea?

        init(coordinator: Coordinator) {
            let mask: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .resizable]
            closeButton = NSWindow.standardWindowButton(.closeButton, for: mask)
            miniaturizeButton = NSWindow.standardWindowButton(.miniaturizeButton, for: mask)
            zoomButton = NSWindow.standardWindowButton(.zoomButton, for: mask)
            super.init(frame: NSRect(origin: .zero, size: MacReaderTrafficLightsView.groupSize))

            if let closeButton {
                closeButton.target = coordinator
                closeButton.action = #selector(Coordinator.handleClose(_:))
                closeButton.frame.origin = NSPoint(x: 0, y: 0)
                addSubview(closeButton)
            }
            if let miniaturizeButton {
                miniaturizeButton.isEnabled = false
                miniaturizeButton.frame.origin = NSPoint(x: 20, y: 0)
                addSubview(miniaturizeButton)
            }
            if let zoomButton {
                zoomButton.target = coordinator
                zoomButton.action = #selector(Coordinator.handleZoom(_:))
                zoomButton.frame.origin = NSPoint(x: 40, y: 0)
                addSubview(zoomButton)
            }
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        override var intrinsicContentSize: NSSize {
            MacReaderTrafficLightsView.groupSize
        }

        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            if let trackingArea {
                removeTrackingArea(trackingArea)
            }
            let area = NSTrackingArea(
                rect: bounds,
                options: [.mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect],
                owner: self,
                userInfo: nil
            )
            addTrackingArea(area)
            trackingArea = area
        }

        override func mouseEntered(with event: NSEvent) {
            super.mouseEntered(with: event)
            refreshAppearance()
        }

        override func mouseExited(with event: NSEvent) {
            super.mouseExited(with: event)
            refreshAppearance()
        }

        func refreshAppearance() {
            closeButton?.needsDisplay = true
            miniaturizeButton?.needsDisplay = true
            zoomButton?.needsDisplay = true
        }
    }
}

/// Captures two-finger trackpad scroll events on the reader window while zoomed in so panning works
/// smoothly without click-dragging, while letting normal scrolling pass through at 1.0x or over controls.
struct MacReaderTrackpadPanMonitor: NSViewRepresentable {
    let canPan: @MainActor (CGPoint) -> Bool
    let onPan: @MainActor (CGSize) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(canPan: canPan, onPan: onPan)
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
        context.coordinator.canPan = canPan
        context.coordinator.onPan = onPan
        context.coordinator.attach(to: nsView.window)
    }

    static func dismantleNSView(_ nsView: MonitorNSView, coordinator: Coordinator) {
        coordinator.detach()
    }

    @MainActor
    final class Coordinator {
        var canPan: @MainActor (CGPoint) -> Bool
        var onPan: @MainActor (CGSize) -> Void
        private weak var observedWindow: NSWindow?
        private var eventMonitor: Any?

        init(
            canPan: @escaping @MainActor (CGPoint) -> Bool,
            onPan: @escaping @MainActor (CGSize) -> Void
        ) {
            self.canPan = canPan
            self.onPan = onPan
        }

        func attach(to window: NSWindow?) {
            observedWindow = window
            guard window != nil else {
                removeMonitor()
                return
            }
            installMonitorIfNeeded()
        }

        func detach() {
            removeMonitor()
            observedWindow = nil
        }

        private func installMonitorIfNeeded() {
            guard eventMonitor == nil else { return }
            eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                guard let self,
                      let window = self.observedWindow,
                      event.window === window,
                      self.canPan(event.locationInWindow)
                else {
                    return event
                }
                let delta = GestureHandler.trackpadPanDelta(
                    deltaX: event.scrollingDeltaX,
                    deltaY: event.scrollingDeltaY,
                    hasPreciseDeltas: event.hasPreciseScrollingDeltas
                )
                guard delta != .zero else { return nil }
                self.onPan(delta)
                return nil
            }
        }

        private func removeMonitor() {
            if let eventMonitor {
                NSEvent.removeMonitor(eventMonitor)
                self.eventMonitor = nil
            }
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
