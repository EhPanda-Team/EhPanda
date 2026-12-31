import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import DownloadClient
import FavoritesClient
@testable import FavoritesFeature
import Foundation
import GalleryClient
import GalleryFeature
import HapticsClient
import NetworkingFeature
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

    /// - Parameters:
    ///   - favoritesIndex: The category the list is of; `-1` is All.
    ///   - loadingState: `.loading` keeps a reload from starting, for a test that only follows the selection.
    @MainActor
    private static func makeStore(
        gids: [String] = ["1", "2", "3"],
        favoritesIndex: Int = -1,
        loadingState: LoadingState = .idle,
        cookieClient: CookieClient = .previewLoggedIn,
        favoritesClient: FavoritesClient = .noop,
        galleryClient: GalleryClient = .unimplemented
    ) -> TestStoreOf<FavoritesReducer> {
        var state = FavoritesReducer.State()
        state.favoritesIndex = favoritesIndex
        state.rawGalleries[favoritesIndex] = gids.map(Self.makeGallery(gid:))
        state.rawLoadingState[favoritesIndex] = loadingState
        state.rawPageNumber[favoritesIndex] = PageNumber()
        return TestStore(initialState: state, reducer: FavoritesReducer.init) {
            $0.cookieClient = cookieClient
            $0.favoritesClient = favoritesClient
            $0.galleryClient = galleryClient
            $0.hapticsClient = .noop
        }
    }

    /// Starts select mode and chooses the galleries, in the order given.
    @MainActor
    private static func select(_ gids: [String], in store: TestStoreOf<FavoritesReducer>) async {
        let exhaustivity = store.exhaustivity
        store.exhaustivity = .off
        await store.send(.selectTapped)
        for gid in gids {
            await store.send(.toggleSelection(gid: gid))
        }
        store.exhaustivity = exhaustivity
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

    @MainActor
    @Test(arguments: [-1, 1])
    func anotherSortOrderEndsSelectModeAndTheSameOneDoesNot(favoritesIndex: Int) async {
        let store = Self.makeStore(favoritesIndex: favoritesIndex, loadingState: .loading)
        store.exhaustivity = .off
        await store.send(.binding(.set(\.sortOrder, .favoritedTime)))
        await Self.select(["1"], in: store)

        await store.send(.selectSortOrder(.favoritedTime))
        #expect(store.state.selection.selectedIDs == ["1"])

        await store.send(.selectSortOrder(.lastUpdateTime))
        await store.receive(\.fetchGalleries)
        #expect(store.state.selection == GallerySelection())
    }

    @MainActor
    @Test(arguments: [-1, 1])
    func anotherSubmittedSearchEndsSelectModeAndTheSameOneDoesNot(favoritesIndex: Int) async {
        let store = Self.makeStore(favoritesIndex: favoritesIndex, loadingState: .loading)
        await Self.select(["1"], in: store)

        // The query on screen already, from the search field or from quick search: nothing happens.
        await store.send(.fetchGalleries(keyword: ""))
        await store.send(.fetchGalleries(keyword: "new")) {
            $0.selection = GallerySelection()
        }
    }

    @MainActor
    @Test(arguments: [-1, 1])
    func nothingReloadsWhileSelecting(favoritesIndex: Int) async {
        // The gallery client is unimplemented, so a request would fail the test.
        let store = Self.makeStore(favoritesIndex: favoritesIndex)
        await Self.select(["2"], in: store)

        await store.send(.fetchGalleries())
    }

    @MainActor
    @Test(arguments: [-1, 1])
    func loadingMoreKeepsTheSelection(favoritesIndex: Int) async {
        var galleryClient = GalleryClient.unimplemented
        galleryClient.fetchMoreFavoritesGalleries = { _, _, _, _ in
            FavoritesGalleriesResult(pageNumber: PageNumber(), galleries: [Self.makeGallery(gid: "4")])
        }
        var state = FavoritesReducer.State()
        state.favoritesIndex = favoritesIndex
        state.rawGalleries[favoritesIndex] = [Self.makeGallery(gid: "1"), Self.makeGallery(gid: "2")]
        state.rawPageNumber[favoritesIndex] = PageNumber(nextCursor: "2-100")
        let store = TestStore(initialState: state, reducer: FavoritesReducer.init) {
            $0.cookieClient = .previewLoggedIn
            $0.galleryClient = galleryClient
            $0.hapticsClient = .noop
        }
        await Self.select(["2"], in: store)

        store.exhaustivity = .off
        await store.send(.fetchMoreGalleries)
        await store.receive(\.fetchMoreGalleriesDone)
        #expect(store.state.galleries?.map(\.gid) == ["1", "2", "4"])
        #expect(store.state.selection.isActive)
        #expect(store.state.selection.selectedIDs == ["2"])
    }

    @MainActor
    @Test(arguments: [-1, 1])
    func aGalleryNoLongerLoadedLeavesTheSelection(favoritesIndex: Int) async {
        let store = Self.makeStore(favoritesIndex: favoritesIndex)
        await Self.select(["1", "2"], in: store)

        store.exhaustivity = .off
        await store.send(.externalFavoritesRemoved(["2"]))
        #expect(store.state.selection.isActive)
        #expect(store.state.selection.selectedIDs == ["1"])
    }

    @MainActor
    @Test
    func signingOutEndsSelectMode() async {
        let (changes, continuation) = AsyncStream<Void>.makeStream()
        var cookies = CookieClient.testing(memberID: "fixture", passHash: "fixture")
        cookies.cookiesDidChange = { changes }
        let store = Self.makeStore(favoritesIndex: 1, cookieClient: cookies)
        store.dependencies.downloadClient = .noop
        await Self.select(["1"], in: store)

        let observation = await store.send(.onPresented)
        await store.receive(\.observeDownloads)
        cookies.clearAll()
        continuation.yield(())
        await store.receive(\.signedOut) {
            $0.selection = GallerySelection()
        }
        continuation.finish()
        await observation.finish()
        await store.finish()
    }

    @MainActor
    @Test(arguments: [-1, 1])
    func movingTheSelectionActsInListOrderAndEndsSelectMode(favoritesIndex: Int) async {
        let moved = LockIsolated<[[String]]>([])
        var client = FavoritesClient.noop
        client.moveFavorites = { _, gids, _ in moved.withValue({ $0.append(gids) }) }
        let store = Self.makeStore(favoritesIndex: favoritesIndex, favoritesClient: client)
        await Self.select(["3", "1"], in: store)
        store.exhaustivity = .off

        await store.send(.moveSelectionTapped)
        await store.receive(\.favorites.openSelectionCategoryPicker)
        await store.send(.favorites(.selectionCategoryPicked(gids: ["1", "3"], slot: 5)))
        await store.receive(\.favorites.delegate.didMove)
        await store.finish()

        #expect(moved.value == [["1", "3"]])
        #expect(store.state.selection == GallerySelection())
        // All keeps what moved; a category does not.
        #expect(store.state.galleries?.map(\.gid) == (favoritesIndex == -1 ? ["1", "2", "3"] : ["2"]))
    }

    @MainActor
    @Test(arguments: [-1, 1])
    func removingTheSelectionEndsSelectModeOnceConfirmed(favoritesIndex: Int) async {
        let removed = LockIsolated<[[String]]>([])
        var client = FavoritesClient.noop
        client.removeFavorites = { _, gids in removed.withValue({ $0.append(gids) }) }
        let store = Self.makeStore(favoritesIndex: favoritesIndex, favoritesClient: client)
        await Self.select(["3", "1"], in: store)
        store.exhaustivity = .off

        await store.send(.removeSelectionTapped)
        await store.receive(\.favorites.openRemoveConfirmation)
        #expect(removed.value.isEmpty)
        #expect(store.state.selection.selectedIDs == ["1", "3"])

        await store.send(.favorites(.removeConfirmation(.presented(.confirm(gids: ["1", "3"])))))
        await store.receive(\.favorites.delegate.didRemove)
        await store.finish()

        #expect(removed.value == [["1", "3"]])
        #expect(store.state.selection == GallerySelection())
        #expect(store.state.galleries?.map(\.gid) == ["2"])
        #expect(store.state.pendingVoiceOverFocus == .gallery("2"))
    }

    @MainActor
    @Test(arguments: [-1, 1])
    func aFailedRemovalKeepsTheSelection(favoritesIndex: Int) async {
        let store = Self.makeStore(favoritesIndex: favoritesIndex, favoritesClient: .failing(.networkingFailed))
        await Self.select(["1", "3"], in: store)
        let selection = store.state.selection
        store.exhaustivity = .off

        await store.send(.removeSelectionTapped)
        await store.receive(\.favorites.openRemoveConfirmation)
        await store.send(.favorites(.removeConfirmation(.presented(.confirm(gids: ["1", "3"])))))
        await store.receive(\.favorites.removeDone)
        await store.finish()

        #expect(store.state.selection == selection)
        #expect(store.state.favorites.selectionRequest == nil)
        #expect(store.state.galleries?.map(\.gid) == ["1", "2", "3"])
    }

    @MainActor
    @Test(arguments: [-1, 1])
    func aFailedMoveKeepsTheSelection(favoritesIndex: Int) async {
        let store = Self.makeStore(favoritesIndex: favoritesIndex, favoritesClient: .failing(.networkingFailed))
        await Self.select(["1", "3"], in: store)
        let selection = store.state.selection
        store.exhaustivity = .off

        await store.send(.favorites(.selectionCategoryPicked(gids: ["1", "3"], slot: 5)))
        await store.receive(\.favorites.moveDone)
        await store.finish()

        #expect(store.state.selection == selection)
        #expect(store.state.galleries?.map(\.gid) == ["1", "2", "3"])
    }

    @MainActor
    @Test(arguments: [-1, 1])
    func galleriesNotActedOnStaySelected(favoritesIndex: Int) async {
        let store = Self.makeStore(favoritesIndex: favoritesIndex)
        await Self.select(["1", "2"], in: store)

        store.exhaustivity = .off
        await store.send(.favorites(.delegate(.didRemove(gids: ["1"]))))
        #expect(store.state.selection.isActive)
        #expect(store.state.selection.selectedIDs == ["2"])
    }

    @MainActor
    @Test(arguments: [-1, 1])
    func moveAndRemoveDoNothingWithoutASelection(favoritesIndex: Int) async {
        let store = Self.makeStore(favoritesIndex: favoritesIndex)

        await store.send(.moveSelectionTapped)
        await store.send(.removeSelectionTapped)
        await Self.select([], in: store)
        await store.send(.moveSelectionTapped)
        await store.send(.removeSelectionTapped)
    }

    @MainActor
    @Test(arguments: [-1, 1])
    func moveAndRemoveDoNothingWhileOneOfThemRuns(favoritesIndex: Int) async {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        var client = FavoritesClient.noop
        client.moveFavorites = { _, _, _ in
            for await _ in stream {
                break
            }
        }
        let store = Self.makeStore(favoritesIndex: favoritesIndex, favoritesClient: client)
        await Self.select(["1"], in: store)
        store.exhaustivity = .off

        await store.send(.favorites(.selectionCategoryPicked(gids: ["1"], slot: 3)))
        await store.send(.moveSelectionTapped)
        await store.send(.removeSelectionTapped)
        await store.skipReceivedActions(strict: false)
        #expect(store.state.favorites.destination == nil)
        #expect(store.state.favorites.removeConfirmation == nil)

        continuation.yield(())
        continuation.finish()
        await store.finish()
    }
}
