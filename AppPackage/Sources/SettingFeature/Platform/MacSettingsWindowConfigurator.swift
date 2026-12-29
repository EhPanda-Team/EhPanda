#if os(macOS)
import AppKit
import SwiftUI

/// Configures the macOS Settings window to use unified single-row toolbar chrome so the pane title,
/// optional subtitle (for example on About), sidebar toggle, and pushed subpage controls align with
/// macOS System Settings instead of the legacy stacked preference-window toolbar.
struct MacSettingsWindowConfigurator: NSViewRepresentable {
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
        }

        func applyToolbarStyleIfNeeded() {
            guard let window else { return }
            if window.toolbarStyle != .unified {
                window.toolbarStyle = .unified
            }
            if window.titleVisibility != .visible {
                window.titleVisibility = .visible
            }
            if let toolbar = window.toolbar, toolbar.displayMode != .iconOnly {
                toolbar.displayMode = .iconOnly
            }
        }
    }
}
#endif
