public import AppModels
#if !os(macOS)
import AutomationIdentifiers
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import Sharing
#endif
public import SwiftUI

/// A shared picker for the presentation of one semantic gallery list.
public struct GalleryLayoutPicker: View {
    #if !os(macOS)
    @Shared(.setting) private var setting: Setting
    #endif
    private let scope: GalleryListScope

    public init(scope: GalleryListScope) {
        self.scope = scope
    }

    public var body: some View {
        #if os(macOS)
        EmptyView()
        #else
        Menu {
            Picker(.RLocalizable.layout, selection: Binding($setting).galleryListPresentation[scope]) {
                Label(.RLocalizable.list, systemSymbol: .listBullet)
                    .tag(GalleryListDisplayMode.row)
                Label(.RLocalizable.grid, systemSymbol: .squareGrid2x2)
                    .tag(GalleryListDisplayMode.grid)
            }
        } label: {
            Label(
                .RLocalizable.layout,
                systemSymbol: setting.galleryListPresentation[scope] == .row ? .listBullet : .squareGrid2x2
            )
        }
        .accessibilityLabel(.RLocalizable.layout)
        .accessibilityValue(setting.galleryListPresentation[scope] == .row ? .RLocalizable.list : .RLocalizable.grid)
        .accessibilityIdentifier(AccessibilityIdentifiers.galleryLayout(scope: scope.rawValue))
        #endif
    }
}
