#if os(macOS)
import AppKit
import SwiftUI

/// Configures the macOS Settings window to keep unified 52pt toolbar chrome without a legacy
/// narrow titlebar fallback or baseline hairline when `.toolbar(removing: .sidebarToggle)` leaves
/// a root pane with no visible toolbar buttons.
struct MacSettingsWindowConfigurator: NSViewRepresentable {
    static let fallbackToolbarIdentifier = NSToolbar.Identifier("EhPandaSettingsUnifiedToolbar")

    static func configure(_ window: NSWindow) {
        let toolbar: NSToolbar
        if let existing = window.toolbar {
            toolbar = existing
        } else {
            let created = NSToolbar(identifier: fallbackToolbarIdentifier)
            window.toolbar = created
            toolbar = created
        }
        if window.toolbarStyle != .unified {
            window.toolbarStyle = .unified
        }
        if window.titleVisibility != .visible {
            window.titleVisibility = .visible
        }
        if toolbar.displayMode != .iconOnly {
            toolbar.displayMode = .iconOnly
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
