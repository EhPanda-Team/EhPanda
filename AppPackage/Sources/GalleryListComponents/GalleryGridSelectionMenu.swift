import AppComponents
public import AppModels
import AppTools
public import Foundation
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import Sharing
import SwiftUI

/// The sections and items of ``GalleryGridBatchContextMenu``, in display order, separated from SwiftUI so unit tests
/// can inspect them on every platform.
public struct GalleryGridBatchMenuLayout: Equatable, Sendable {
    public enum Item: Equatable, Sendable {
        case copyLink
        case openInBrowser
        case addToFavorites
        case changeCategory(disabledSlot: Int?)
        case removeFromFavorites
    }

    public let targetURLs: [URL]
    public let unfavorited: [Gallery]
    public let favorited: [Gallery]
    public let sections: [[Item]]

    public init(
        targets: [Gallery],
        favoriteMarks: [String: FavoriteMark],
        isSignedIn: Bool,
        user: User
    ) {
        targetURLs = targets.compactMap(\.galleryURL)

        var builtSections = [[Item]]()
        if !targetURLs.isEmpty {
            builtSections.append([.copyLink, .openInBrowser])
        }

        if isSignedIn {
            let effectiveGalleries = targets.map({
                $0.applying(favoriteMarks: favoriteMarks, user: user)
            })
            unfavorited = effectiveGalleries.filter({ !$0.isFavorite })
            favorited = effectiveGalleries.filter(\.isFavorite)
            let distinctSlots = Set(favorited.compactMap(\.favoriteTagIndex))
            let sharedSlot = distinctSlots.count == 1 ? distinctSlots.first : nil

            var favoritesItems = [Item]()
            if !unfavorited.isEmpty {
                favoritesItems.append(.addToFavorites)
            }
            if !favorited.isEmpty {
                favoritesItems.append(.changeCategory(disabledSlot: sharedSlot))
                favoritesItems.append(.removeFromFavorites)
            }
            if !favoritesItems.isEmpty {
                builtSections.append(favoritesItems)
            }
        } else {
            unfavorited = []
            favorited = []
        }

        sections = builtSections
    }
}

#if os(macOS)
/// Multi-selection context menu shown when right-clicking a selected gallery tile in a macOS `GalleryList` grid.
struct GalleryGridBatchContextMenu: View {
    @Environment(\.openURL) private var openURL
    @SharedReader(.favoriteMarks) private var favoriteMarks: [String: FavoriteMark]

    let targets: [Gallery]
    let favoriteActions: GalleryListFavoriteActions?

    private var layout: GalleryGridBatchMenuLayout {
        GalleryGridBatchMenuLayout(
            targets: targets,
            favoriteMarks: favoriteMarks,
            isSignedIn: favoriteActions?.isSignedIn == true,
            user: favoriteActions?.user ?? User()
        )
    }

    var body: some View {
        let menuLayout = layout
        ForEach(Array(menuLayout.sections.enumerated()), id: \.offset) { _, items in
            Section {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    menuItemView(item, layout: menuLayout)
                }
            }
        }
    }

    @ViewBuilder
    private func menuItemView(
        _ item: GalleryGridBatchMenuLayout.Item, layout: GalleryGridBatchMenuLayout
    ) -> some View {
        switch item {
        case .copyLink:
            Button {
                MacGridSelectionPlatform.copyLinksToPasteboard(layout.targetURLs)
            } label: {
                Label(.RLocalizable.menuCopyLink, systemSymbol: .documentOnDocument)
            }

        case .openInBrowser:
            Button {
                for url in layout.targetURLs {
                    openURL(url)
                }
            } label: {
                Label(.RLocalizable.openInBrowser, systemSymbol: .safari)
            }

        case .addToFavorites:
            if let favoriteActions {
                Menu {
                    GalleryFavoritesCategoryMenuItems(user: favoriteActions.user, behavior: .add) { slot in
                        favoriteActions.onAddBatch(layout.unfavorited, slot)
                    }
                } label: {
                    Label(.RLocalizable.addToFavorites, systemSymbol: .heart)
                }
            }

        case .changeCategory(let disabledSlot):
            if let favoriteActions {
                Menu {
                    GalleryFavoritesCategoryMenuItems(
                        user: favoriteActions.user,
                        behavior: .changeDisablingCurrent(disabledSlot)
                    ) { slot in
                        favoriteActions.onChangeCategoryBatch(layout.favorited, slot)
                    }
                } label: {
                    Label(.RLocalizable.changeCategory, systemSymbol: .heartFill)
                }
            }

        case .removeFromFavorites:
            if let favoriteActions {
                Button(role: .destructive) {
                    favoriteActions.onRemoveBatch(layout.favorited)
                } label: {
                    Label(.RLocalizable.removeFromFavorites, systemSymbol: .heartSlash)
                }
            }
        }
    }
}
#endif
