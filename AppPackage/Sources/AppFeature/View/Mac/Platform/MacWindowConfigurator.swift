#if os(macOS)
import AppKit
import SwiftUI

enum MacWindowToolbarKind: Equatable {
    case unified
}

@MainActor
final class MacWindowHandle {
    private weak var window: NSWindow?

    func attach(_ window: NSWindow?) {
        self.window = window
    }

    func closeIfVisible() {
        guard let window, window.isVisible else { return }
        window.close()
    }
}

struct MacWindowConfigurator: NSViewRepresentable {
    var handle: MacWindowHandle?
    var toolbarKind: MacWindowToolbarKind?
    var isSetupAssistantWindow = false
    var onChromeHeightChange: (@MainActor (CGFloat) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(
            handle: handle,
            toolbarKind: toolbarKind,
            isSetupAssistantWindow: isSetupAssistantWindow,
            onChromeHeightChange: onChromeHeightChange
        )
    }

    func makeNSView(context: Context) -> WindowConfiguratorNSView {
        let view = WindowConfiguratorNSView()
        let coordinator = context.coordinator
        view.onWindowDidChange = { window in
            coordinator.attach(to: window)
        }
        return view
    }

    func updateNSView(_ nsView: WindowConfiguratorNSView, context: Context) {
        let coordinator = context.coordinator
        coordinator.handle = handle
        coordinator.toolbarKind = toolbarKind
        coordinator.isSetupAssistantWindow = isSetupAssistantWindow
        coordinator.onChromeHeightChange = onChromeHeightChange
        coordinator.attach(to: nsView.window)
    }

    static func dismantleNSView(_ nsView: WindowConfiguratorNSView, coordinator: Coordinator) {
        coordinator.detach()
    }

    @MainActor
    final class Coordinator {
        var handle: MacWindowHandle?
        var toolbarKind: MacWindowToolbarKind?
        var isSetupAssistantWindow: Bool
        var onChromeHeightChange: (@MainActor (CGFloat) -> Void)?
        private weak var observedWindow: NSWindow?
        private var lastReportedChromeHeight: CGFloat?

        init(
            handle: MacWindowHandle?,
            toolbarKind: MacWindowToolbarKind?,
            isSetupAssistantWindow: Bool,
            onChromeHeightChange: (@MainActor (CGFloat) -> Void)?
        ) {
            self.handle = handle
            self.toolbarKind = toolbarKind
            self.isSetupAssistantWindow = isSetupAssistantWindow
            self.onChromeHeightChange = onChromeHeightChange
        }

        func attach(to window: NSWindow?) {
            handle?.attach(window)
            guard let window else {
                observedWindow = nil
                return
            }
            let isNewWindow = observedWindow !== window
            observedWindow = window
            applyConfiguration(to: window)
            if isNewWindow {
                Task { @MainActor [weak self, weak window] in
                    await Task.yield()
                    guard let self, let window, self.observedWindow === window else { return }
                    self.applyConfiguration(to: window)
                }
            }
        }

        func detach() {
            handle?.attach(nil)
            observedWindow = nil
            lastReportedChromeHeight = nil
        }

        private func applyConfiguration(to window: NSWindow) {
            if isSetupAssistantWindow {
                window.titlebarAppearsTransparent = true
                window.titleVisibility = .hidden
                window.isMovableByWindowBackground = true
                window.standardWindowButton(.closeButton)?.isEnabled = true
                window.standardWindowButton(.miniaturizeButton)?.isEnabled = true
                window.standardWindowButton(.zoomButton)?.isEnabled = false
                window.styleMask.remove(.resizable)
            }
            if let toolbarKind {
                switch toolbarKind {
                case .unified:
                    if window.toolbarStyle != .unified {
                        window.toolbarStyle = .unified
                    }
                }
            }
            if let onChromeHeightChange {
                let layoutHeight = window.contentLayoutRect.height
                let chromeHeight = max(window.frame.height - layoutHeight, 0)
                if lastReportedChromeHeight.map({ abs($0 - chromeHeight) > 0.5 }) ?? true {
                    lastReportedChromeHeight = chromeHeight
                    onChromeHeightChange(chromeHeight)
                }
            }
        }
    }
}

final class WindowConfiguratorNSView: NSView {
    var onWindowDidChange: (@MainActor (NSWindow?) -> Void)?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        onWindowDidChange?(window)
    }
}
#endif
