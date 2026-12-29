import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

/// The toolbar's overflow menu: SwiftUI's `ToolbarOverflowMenu` on iOS and visionOS, where the bar folds its actions
/// into the system's own menu. macOS has no such menu, so its twin is one toolbar item with a pull-down menu of the
/// same content until the macOS toolbars are designed (D-16, Phase 26).
public struct PlatformToolbarOverflowMenu<Content: View>: ToolbarContent {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some ToolbarContent {
        #if os(macOS)
        ToolbarItem(placement: .automatic) {
            Menu {
                content
            } label: {
                Label(.RLocalizable.actions, systemSymbol: .ellipsisCircle)
            }
            .menuIndicator(.hidden)
        }
        #else
        ToolbarOverflowMenu {
            content
        }
        #endif
    }
}
