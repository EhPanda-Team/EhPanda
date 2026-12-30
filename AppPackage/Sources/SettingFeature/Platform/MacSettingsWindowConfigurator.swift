#if os(macOS)
import AppKit
import SwiftUI

/// Configures the macOS Settings window to keep unified 52pt toolbar chrome without mutating
/// `window.toolbar` behind SwiftUI's `AppKitWindowController` KVO observers.
struct MacSettingsWindowConfigurator: NSViewRepresentable {
    static func configure(_ window: NSWindow) {
        if window.toolbarStyle != .unified {
            window.toolbarStyle = .unified
        }
        if window.titleVisibility != .visible {
            window.titleVisibility = .visible
        }
        if let existing = window.toolbar, existing.displayMode != .iconOnly {
            existing.displayMode = .iconOnly
        }
    }

    func makeNSView(context: Context) -> ConfiguratorView {
        ConfiguratorView()
    }

    func updateNSView(_ nsView: ConfiguratorView, context: Context) {
        nsView.applyToolbarStyleIfNeeded()
    }

    final class ConfiguratorView: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            applyToolbarStyleIfNeeded()
            guard let window else { return }
            Task { @MainActor [weak self, weak window] in
                await Task.yield()
                guard let self, let window, self.window === window else { return }
                MacSettingsWindowConfigurator.configure(window)
            }
        }

        func applyToolbarStyleIfNeeded() {
            guard let window else { return }
            MacSettingsWindowConfigurator.configure(window)
        }
    }
}
#endif
