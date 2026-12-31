import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import DownloadClient
import FavoritesClient
@testable import FavoritesFeature
import Foundation
import GalleryClient
import HapticsClient
import NetworkingFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct FavoritesMacSelectionTests {
    private static func makeGallery(gid: String) -> Gallery {
        Gallery(
            gid: gid,
            token: "tok-\(gid)",
            title: "Gallery \(gid)",
            rating: 4.0,
            tags: [],
            category: .doujinshi,
            pageCount: 16,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil
        )
    }

    @MainActor
    private static func makeStore(
        gids: [String] = ["1", "2", "3", "4"],
        sortOrder: FavoritesSortOrder = .favoritedTime,
        galleriesByOrder: [FavoritesSortOrder: [String]] = [:],
        cookieClient: CookieClient = .previewLoggedIn
    ) -> TestStoreOf<FavoritesReducer> {
        var state = FavoritesReducer.State()
        state.favoritesIndex = -1
        state.sortOrder = sortOrder
        state.rawGalleries[-1] = gids.map(Self.makeGallery(gid:))
        state.rawLoadingState[-1] = .idle
        state.rawPageNumber[-1] = PageNumber()
        return TestStore(initialState: state, reducer: FavoritesReducer.init) {
            $0.cookieClient = cookieClient
            $0.favoritesClient = .noop
            $0.galleryClient = .unimplemented
            $0.galleryClient.fetchFavoritesGalleries = { _, _, _, requestedSort in
                let order = requestedSort ?? sortOrder
                let orderedGIDs = galleriesByOrder[order] ?? gids
                return FavoritesGalleriesResult(
                    pageNumber: PageNumber(),
                    sortOrder: order,
                    galleries: orderedGIDs.map(Self.makeGallery(gid:))
                )
            }
            $0.hapticsClient = .noop
        }
    }

    @MainActor
    @Test
    func clickToggleRangeSelectAllMarqueeAndEscape() async {
        let store = Self.makeStore()

        // Plain click selects one without entering iOS select mode.
        await store.send(.selectGallery(gid: "2", modifier: .none)) {
            $0.selection = GallerySelection(selectedIDs: ["2"], anchorID: "2")
        }
        // Shift-click selects the range from anchor 2 to 4.
        await store.send(.selectGallery(gid: "4", modifier: .range)) {
            $0.selection = GallerySelection(selectedIDs: ["2", "3", "4"], anchorID: "2")
        }
        // Command-click toggles 3 off and moves anchor to 3.
        await store.send(.selectGallery(gid: "3", modifier: .toggle)) {
            $0.selection = GallerySelection(selectedIDs: ["2", "4"], anchorID: "3")
        }
        // Marquee updates selection.
        await store.send(
            .updateMarqueeSelection(intersectingGIDs: ["1", "2"], baseSelection: ["2", "4"], modifier: .none)
        ) {
            $0.selection.selectedIDs = ["1", "2"]
        }
        // Select All selects all visible galleries.
        await store.send(.selectAllVisible) {
            $0.selection = GallerySelection(selectedIDs: ["1", "2", "3", "4"], anchorID: "3")
        }
        // Escape / empty click clears selection.
        await store.send(.endSelection) {
            $0.selection = GallerySelection()
        }
    }

    @MainActor
    @Test
    func sortChangeClearsPriorSelectionAndComputesRangeInNewOrder() async {
        let store = Self.makeStore(
            gids: ["1", "2", "3", "4"],
            sortOrder: .favoritedTime,
            galleriesByOrder: [
                .favoritedTime: ["1", "2", "3", "4"],
                .lastUpdateTime: ["4", "2", "1", "3"]
            ]
        )

        await store.send(.selectGallery(gid: "1", modifier: .none)) {
            $0.selection = GallerySelection(selectedIDs: ["1"], anchorID: "1")
        }
        await store.send(.selectSortOrder(.lastUpdateTime)) {
            $0.selection = GallerySelection()
        }
        await store.receive(\.fetchGalleries) {
            $0.rawLoadingState[-1] = .loading
        }
        await store.receive(\.fetchGalleriesDone) {
            $0.rawLoadingState[-1] = .idle
            $0.rawGalleries[-1] = ["4", "2", "1", "3"].map(Self.makeGallery(gid:))
            $0.sortOrder = .lastUpdateTime
        }

        // Range selection after sort change uses the new order ["4", "2", "1", "3"].
        await store.send(.selectGallery(gid: "4", modifier: .none)) {
            $0.selection = GallerySelection(selectedIDs: ["4"], anchorID: "4")
        }
        await store.send(.selectGallery(gid: "1", modifier: .range)) {
            $0.selection = GallerySelection(selectedIDs: ["4", "2", "1"], anchorID: "4")
        }
    }

    @MainActor
    @Test
    func categoryAndSearchClearSelectionAndPruningDropsRemovedItems() async {
        let store = Self.makeStore()

        await store.send(.selectGallery(gid: "1", modifier: .none)) {
            $0.selection = GallerySelection(selectedIDs: ["1"], anchorID: "1")
        }
        await store.send(.binding(.set(\.keyword, "test"))) {
            $0.keyword = "test"
            $0.selection = GallerySelection()
        }

        await store.send(.selectGallery(gid: "1", modifier: .none)) {
            $0.selection = GallerySelection(selectedIDs: ["1"], anchorID: "1")
        }
        await store.send(.selectGallery(gid: "2", modifier: .toggle)) {
            $0.selection = GallerySelection(selectedIDs: ["1", "2"], anchorID: "2")
        }
        await store.send(.externalFavoritesRemoved(["2"])) {
            $0.rawGalleries[-1] = ["1", "3", "4"].map(Self.makeGallery(gid:))
            $0.selection = GallerySelection(selectedIDs: ["1"], anchorID: nil)
        }
    }
}
