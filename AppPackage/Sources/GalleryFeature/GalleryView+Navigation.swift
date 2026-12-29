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
        ToolbarItemGroup(placement: .primaryAction) {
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
            Menu {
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
            } label: {
                Label(.more, systemSymbol: .ellipsis)
            }
            .menuIndicator(.hidden)
            Button {
                store.send(.toggleInspector)
            } label: {
                Label(
                    store.inspector != nil ? .inspectorHide : .inspectorShow,
                    systemSymbol: .sidebarTrailing
                )
            }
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
}
