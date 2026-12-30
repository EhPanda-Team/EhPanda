#if os(macOS)
import AppComponents
import AppModels
import AppTools
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import Sharing
import SwiftUI

/// Multi-selection context menu shown when right-clicking a selected gallery tile in a macOS `GalleryList` grid.
struct GalleryGridBatchContextMenu: View {
    @Environment(\.openURL) private var openURL
    @SharedReader(.favoriteMarks) private var favoriteMarks: [String: FavoriteMark]

    let targets: [Gallery]
    let favoriteActions: GalleryListFavoriteActions?

    private var targetURLs: [URL] {
        targets.compactMap(\.galleryURL)
    }

    var body: some View {
        if !targetURLs.isEmpty {
            Section {
                Button {
                    MacGridSelectionPlatform.copyLinksToPasteboard(targetURLs)
                } label: {
                    Label(.RLocalizable.menuCopyLink, systemSymbol: .documentOnDocument)
                }

                Button {
                    for url in targetURLs {
                        openURL(url)
                    }
                } label: {
                    Label(.RLocalizable.openInBrowser, systemSymbol: .safari)
                }
            }
        }

        if let favoriteActions, favoriteActions.isSignedIn {
            let effectiveGalleries = targets.map({
                $0.applying(favoriteMarks: favoriteMarks, user: favoriteActions.user)
            })
            let unfavorited = effectiveGalleries.filter({ !$0.isFavorite })
            let favorited = effectiveGalleries.filter(\.isFavorite)
            let distinctSlots = Set(favorited.compactMap(\.favoriteTagIndex))
            let sharedSlot = distinctSlots.count == 1 ? distinctSlots.first : nil

            Section {
                if !unfavorited.isEmpty {
                    Menu {
                        GalleryFavoritesCategoryMenuItems(user: favoriteActions.user, behavior: .add) { slot in
                            favoriteActions.onAddBatch(unfavorited, slot)
                        }
                    } label: {
                        Label(.RLocalizable.addToFavorites, systemSymbol: .heart)
                    }
                }

                if !favorited.isEmpty {
                    Menu {
                        GalleryFavoritesCategoryMenuItems(
                            user: favoriteActions.user,
                            behavior: .changeDisablingCurrent(sharedSlot)
                        ) { slot in
                            favoriteActions.onChangeCategoryBatch(favorited, slot)
                        }
                    } label: {
                        Label(.RLocalizable.changeCategory, systemSymbol: .heartFill)
                    }

                    Button(role: .destructive) {
                        favoriteActions.onRemoveBatch(favorited)
                    } label: {
                        Label(.RLocalizable.removeFromFavorites, systemSymbol: .heartSlash)
                    }
                }
            }
        }
    }
}
#endif
