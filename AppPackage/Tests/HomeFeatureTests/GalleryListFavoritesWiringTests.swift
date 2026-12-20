import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import FavoritesClient
import Foundation
import GalleryClient
import GalleryFeature
import HapticsClient
@testable import HomeFeature
import NetworkingFeature
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct GalleryListFavoritesWiringTests {
    private func makeGallery(
        gid: String,
        token: String = "tok",
        favoriteTagIndex: Int? = nil,
        favoriteTagName: String? = nil
    ) -> Gallery {
        Gallery(
            gid: gid,
            token: token,
            title: "Gallery \(gid)",
            rating: 4.5,
            tags: [],
            category: .doujinshi,
            pageCount: 24,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil,
            favoriteTagIndex: favoriteTagIndex,
            favoriteTagName: favoriteTagName
        )
    }

    @MainActor
    @Test
    func frontPageReconcilesFavoriteMarksOnlyWhenSignedIn() async {
        let favGallery = makeGallery(gid: "901", favoriteTagIndex: 2, favoriteTagName: "Artbooks")
        let nonFavGallery = makeGallery(gid: "902")

        // Signed-out fetch must not overwrite existing marks.
        let signedOutStorage = InMemoryStorage()
        var signedOutState = withDependencies {
            $0.defaultInMemoryStorage = signedOutStorage
        } operation: {
            @Shared(.favoriteMarks) var marks
            $marks.withLock({ $0 = ["902": .favorited(1)] })
            return FrontPageReducer.State()
        }
        signedOutState.loadingState = .loading

        let signedOutStore = TestStore(initialState: signedOutState, reducer: FrontPageReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.defaultInMemoryStorage = signedOutStorage
            $0.hapticsClient = .noop
        }
        await signedOutStore.send(
            .fetchGalleriesDone(.success(GalleriesResult(
                pageNumber: PageNumber(),
                galleries: [favGallery, nonFavGallery]
            )))
        ) {
            $0.loadingState = .idle
            $0.galleries = [favGallery, nonFavGallery]
        }
        #expect(signedOutStore.state.favorites.favoriteMarks == ["902": .favorited(1)])
        await signedOutStore.finish()

        // Signed-in fetch reconciles both `.favorited` and `.notFavorited`.
        let signedInStorage = InMemoryStorage()
        var signedInState = withDependencies {
            $0.defaultInMemoryStorage = signedInStorage
        } operation: {
            @Shared(.favoriteMarks) var marks
            $marks.withLock({ $0 = ["902": .favorited(1)] })
            return FrontPageReducer.State()
        }
        signedInState.loadingState = .loading

        let signedInStore = TestStore(initialState: signedInState, reducer: FrontPageReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .previewLoggedIn
            $0.defaultInMemoryStorage = signedInStorage
            $0.hapticsClient = .noop
        }
        await signedInStore.send(
            .fetchGalleriesDone(.success(GalleriesResult(
                pageNumber: PageNumber(),
                galleries: [favGallery, nonFavGallery]
            )))
        ) {
            $0.loadingState = .idle
            $0.isSignedIn = true
            $0.galleries = [favGallery, nonFavGallery]
            $0.favorites.$favoriteMarks.withLock { marks in
                marks["901"] = .favorited(2)
                marks["902"] = .notFavorited
            }
        }
        await signedInStore.finish()
    }

    @MainActor
    @Test
    func historyPreservesExistingFavoriteMarksAcrossFetchAndExecutesFavoritesMutations() async {
        let storage = InMemoryStorage()
        let gdataGallery = makeGallery(gid: "950", token: "tok950")
        let addCalled = LockIsolated(false)
        let moveCalled = LockIsolated(false)
        let removeCalled = LockIsolated(false)

        let favoritesClient = FavoritesClient(
            addFavorite: { _, gid, token, slot in
                #expect(gid == "950")
                #expect(token == "tok950")
                #expect(slot == 1)
                addCalled.setValue(true)
            },
            moveFavorites: { _, gids, slot in
                #expect(gids == ["950"])
                #expect(slot == 4)
                moveCalled.setValue(true)
            },
            removeFavorites: { _, gids in
                #expect(gids == ["950"])
                removeCalled.setValue(true)
            }
        )

        var state = withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            @Shared(.favoriteMarks) var marks
            $marks.withLock({ $0 = ["950": .favorited(3)] })
            return HistoryReducer.State()
        }
        state.loadingState = .loading

        let store = TestStore(initialState: state, reducer: HistoryReducer.init) {
            $0.cookieClient = .previewLoggedIn
            $0.defaultInMemoryStorage = storage
            $0.favoritesClient = favoritesClient
            $0.hapticsClient = .noop
        }

        // History gdata responses carry no per-user favorite flags and must preserve session marks.
        await store.send(.fetchGalleriesDone(result: .success([gdataGallery]), endIndex: 1)) {
            $0.loadingState = .idle
            $0.fetchedCount = 1
            $0.galleries = [gdataGallery]
        }
        #expect(store.state.favorites.favoriteMarks == ["950": .favorited(3)])

        // Move through scoped `.favorites`.
        await store.send(.favorites(.move(gids: ["950"], slot: 4))) {
            $0.favorites.inFlightGIDs = ["950"]
        }
        await store.receive({ action in
            if case .favorites(.moveDone(gids: ["950"], slot: 4, .success)) = action { return true }
            return false
        }) {
            $0.favorites.inFlightGIDs = []
            $0.favorites.$favoriteMarks.withLock({ $0["950"] = .favorited(4) })
        }
        await store.receive(\.favorites.delegate.didMove)

        // Remove through scoped `.favorites`.
        await store.send(.favorites(.remove(gids: ["950"]))) {
            $0.favorites.inFlightGIDs = ["950"]
        }
        await store.receive({ action in
            if case .favorites(.removeDone(gids: ["950"], .success)) = action { return true }
            return false
        }) {
            $0.favorites.inFlightGIDs = []
            $0.favorites.$favoriteMarks.withLock({ $0["950"] = .notFavorited })
        }
        await store.receive(\.favorites.delegate.didRemove)

        // Add through scoped `.favorites`.
        await store.send(.favorites(.add(gdataGallery, slot: 1))) {
            $0.favorites.inFlightGIDs = ["950"]
        }
        await store.receive({ action in
            if case .favorites(.addDone(gid: "950", slot: 1, .success)) = action { return true }
            return false
        }) {
            $0.favorites.inFlightGIDs = []
            $0.favorites.$favoriteMarks.withLock({ $0["950"] = .favorited(1) })
        }
        await store.receive(\.favorites.delegate.didAdd)
        await store.finish()

        #expect(addCalled.value)
        #expect(moveCalled.value)
        #expect(removeCalled.value)
    }
}
