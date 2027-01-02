import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI

// MARK: ToolBar
extension GalleryView {
    @ToolbarContentBuilder
    func toolbar() -> some ToolbarContent {
        #if os(macOS)
        ToolbarItem(placement: .navigation) {
            MacGalleryToolbarTitle(title: navigationTitle, isHidden: hidesToolbarTitle)
        }
        .platformSharedBackgroundHidden()

        ToolbarItemGroup(placement: .primaryAction) {
            trailingInspectorToolbarItems
        }
        #elseif os(visionOS)
        ToolbarItemGroup(placement: .platformTopBarTrailing) {
            trailingInspectorToolbarItems
        }
        #else
        PlatformToolbarOverflowMenu {
            Button {
                store.send(.archivesButtonTapped)
            } label: {
                Label(.archivesAction, systemSymbol: .zipperPage)
            }
            .disabled(
                store.galleryDetail == nil || store.loadingState == .loading
                || store.galleryDetail?.archiveURL == nil || !didLogin
            )
            Button {
                store.send(.torrentsButtonTapped)
            } label: {
                let torrentCount = store.galleryDetail?.torrentCount ?? 0
                let title: LocalizedStringResource = torrentCount > 0
                    ? .torrentsCount(count: torrentCount) : .torrents
                Label(title, systemSymbol: .leaf)
            }
            .disabled(
                store.galleryDetail == nil || store.loadingState == .loading
                || (store.galleryDetail?.torrentCount ?? 0 > 0) != true
            )
            Button {
                if let galleryURL = store.gallery.galleryURL {
                    store.send(.shareButtonTapped(galleryURL))
                }
            } label: {
                Label(.RLocalizable.share, systemSymbol: .squareAndArrowUp)
            }
            .disabled(store.galleryDetail == nil || store.loadingState == .loading)
        }
        #endif
    }

    #if os(macOS) || os(visionOS)
    @ViewBuilder
    private var trailingInspectorToolbarItems: some View {
        if let galleryURL = store.gallery.galleryURL {
            ShareLink(item: galleryURL) {
                Label(.RLocalizable.share, systemSymbol: .squareAndArrowUp)
            }
            .disabled(store.galleryDetail == nil || store.loadingState == .loading)
        } else {
            Button {} label: {
                Label(.RLocalizable.share, systemSymbol: .squareAndArrowUp)
            }
            .disabled(true)
        }
        Button {
            store.send(.toggleInspector)
        } label: {
            Label(
                store.inspector != nil ? .inspectorHide : .inspectorShow,
                systemSymbol: .sidebarTrailing
            )
        }
        #if os(visionOS)
        .keyboardShortcut("i", modifiers: [.option, .command])
        #endif
        .help(store.inspector != nil ? .inspectorHide : .inspectorShow)
    }
    #endif
}
