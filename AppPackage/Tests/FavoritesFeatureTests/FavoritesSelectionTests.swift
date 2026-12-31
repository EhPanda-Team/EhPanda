import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
@testable import FavoritesFeature
import Foundation
import HapticsClient
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct FavoritesSelectionTests {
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
        gids: [String] = ["1", "2", "3"],
        cookieClient: CookieClient = .previewLoggedIn
    ) -> TestStoreOf<FavoritesReducer> {
        var state = FavoritesReducer.State()
        state.rawGalleries[state.favoritesIndex] = gids.map(Self.makeGallery(gid:))
        return TestStore(initialState: state, reducer: FavoritesReducer.init) {
            $0.cookieClient = cookieClient
            $0.hapticsClient = .noop
        }
    }

    @MainActor
    @Test
    func selectToggleSelectAllAndEnd() async {
        let store = Self.makeStore()

        await store.send(.selectTapped) {
            $0.selection = GallerySelection(isActive: true)
        }
        await store.send(.toggleSelection(gid: "1")) {
            $0.selection = GallerySelection(isActive: true, selectedIDs: ["1"], anchorID: "1")
        }
        await store.send(.toggleSelection(gid: "2")) {
            $0.selection = GallerySelection(isActive: true, selectedIDs: ["1", "2"], anchorID: "2")
        }
        await store.send(.toggleSelection(gid: "1")) {
            $0.selection = GallerySelection(isActive: true, selectedIDs: ["2"], anchorID: "1")
        }
        // A gallery that is not loaded cannot be chosen.
        await store.send(.toggleSelection(gid: "9"))

        await store.send(.toggleSelectAll) {
            $0.selection = GallerySelection(isActive: true, selectedIDs: ["1", "2", "3"], anchorID: "1")
        }
        await store.send(.toggleSelectAll) {
            $0.selection = GallerySelection(isActive: true)
        }
        await store.send(.endSelection) {
            $0.selection = GallerySelection()
        }
    }

    @MainActor
    @Test
    func selectOnAGalleryStartsSelectModeWithItChosen() async {
        let store = Self.makeStore()

        // A gallery that is not loaded starts nothing.
        await store.send(.selectGalleryTapped(gid: "9"))
        await store.send(.selectGalleryTapped(gid: "2")) {
            $0.selection = GallerySelection(isActive: true, selectedIDs: ["2"], anchorID: "2")
        }
        // While selecting, it leaves the selection as it is.
        await store.send(.selectGalleryTapped(gid: "3"))
    }

    @MainActor
    @Test
    func selectOnAGalleryWhileSignedOutDoesNothing() async {
        let store = Self.makeStore(cookieClient: .noop)

        await store.send(.selectGalleryTapped(gid: "1"))
    }

    @MainActor
    @Test
    func togglingOutsideSelectModeChangesNothing() async {
        let store = Self.makeStore()

        await store.send(.toggleSelection(gid: "1"))
        await store.send(.toggleSelectAll)
    }

    @MainActor
    @Test
    func selectWithoutGalleriesDoesNothing() async {
        let store = Self.makeStore(gids: [])

        await store.send(.selectTapped)
    }

    @MainActor
    @Test
    func selectWhileSignedOutDoesNothing() async {
        let store = Self.makeStore(cookieClient: .noop)

        await store.send(.selectTapped)
    }

    @MainActor
    @Test
    func changingTheCategoryEndsSelectMode() async {
        var state = FavoritesReducer.State()
        state.rawGalleries[state.favoritesIndex] = [Self.makeGallery(gid: "1")]
        // The other category has its galleries already, so changing to it starts no load.
        state.rawGalleries[2] = [Self.makeGallery(gid: "2")]
        let store = TestStore(initialState: state, reducer: FavoritesReducer.init) {
            $0.cookieClient = .previewLoggedIn
            $0.hapticsClient = .noop
        }
        await store.send(.selectTapped) {
            $0.selection = GallerySelection(isActive: true)
        }
        await store.send(.toggleSelection(gid: "1")) {
            $0.selection = GallerySelection(isActive: true, selectedIDs: ["1"], anchorID: "1")
        }

        // The category on screen already: nothing changes.
        await store.send(.setFavoritesIndex(-1))
        await store.send(.setFavoritesIndex(2)) {
            $0.favoritesIndex = 2
            $0.selection = GallerySelection()
        }
    }

    @MainActor
    @Test
    func editingTheQueryEndsSelectMode() async {
        let store = Self.makeStore()

        await store.send(.selectTapped) {
            $0.selection = GallerySelection(isActive: true)
        }
        await store.send(.binding(.set(\.keyword, "abc"))) {
            $0.keyword = "abc"
            $0.selection = GallerySelection()
        }
    }
}
