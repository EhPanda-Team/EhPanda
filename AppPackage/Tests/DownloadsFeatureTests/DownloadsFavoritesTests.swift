import AnalyticsClient
import AppComponents
@testable import AppFeature
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
@testable import DownloadsFeature
import FavoritesClient
@testable import FavoritesFeature
import Foundation
import GalleryClient
import GalleryFeature
import HapticsClient
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct DownloadsFavoritesTests: DownloadFeatureTestCase {
    private struct AddCall: Equatable, Sendable {
        let host: GalleryHost
        let gid: String
        let token: String
        let slot: Int
    }

    private struct MoveCall: Equatable, Sendable {
        let host: GalleryHost
        let gids: [String]
        let slot: Int
    }

    private struct RemoveCall: Equatable, Sendable {
        let host: GalleryHost
        let gids: [String]
    }

    @MainActor
    private func makeStore(
        download: DownloadedGallery,
        initialMarks: [String: FavoriteMark] = [:],
        user: User = User(favoriteCategories: [2: "Artbooks", 4: "Reference"]),
        cookieClient: CookieClient = .previewLoggedIn,
        favoritesClient: FavoritesClient = .noop,
        haptics: LockIsolated<[HapticNotification]> = LockIsolated([]),
        storage: InMemoryStorage = InMemoryStorage()
    ) -> TestStoreOf<DownloadsReducer> {
        var initialState = withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            @Shared(.user) var sharedUser
            $sharedUser.withLock({ $0 = user })
            @Shared(.favoriteMarks) var sharedMarks
            $sharedMarks.withLock({ $0 = initialMarks })
            return DownloadsReducer.State()
        }
        initialState.loadingState = .idle
        initialState.downloads = [download]

        return TestStore(initialState: initialState, reducer: DownloadsReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = cookieClient
            $0.defaultInMemoryStorage = storage
            $0.downloadClient = DownloadClient()
            $0.favoritesClient = favoritesClient
            $0.galleryClient = .unimplemented
            $0.hapticsClient = HapticsClient(
                generateFeedback: { _ in },
                generateNotificationFeedback: { style in
                    haptics.withValue({ $0.append(style) })
                }
            )
        }
    }

    @MainActor
    @Test
    func addMoveAndRemoveUpdateFavoriteMarksWithoutMutatingDownloadsOrManifest() async {
        let download = sampleDownload(
            gid: "5001",
            title: "Downloaded Favorites Sample",
            status: .completed,
            completedPageCount: 2
        )
        let originalManifest = download.manifest

        let addCalls = LockIsolated<[AddCall]>([])
        let moveCalls = LockIsolated<[MoveCall]>([])
        let removeCalls = LockIsolated<[RemoveCall]>([])
        let haptics = LockIsolated<[HapticNotification]>([])

        let client = FavoritesClient(
            addFavorite: { host, gid, token, slot in
                addCalls.withValue({ $0.append(AddCall(host: host, gid: gid, token: token, slot: slot)) })
            },
            moveFavorites: { host, gids, slot in
                moveCalls.withValue({ $0.append(MoveCall(host: host, gids: gids, slot: slot)) })
            },
            removeFavorites: { host, gids in
                removeCalls.withValue({ $0.append(RemoveCall(host: host, gids: gids)) })
            }
        )

        let store = makeStore(download: download, favoritesClient: client, haptics: haptics)

        // Add via Downloads favorites action.
        await store.send(.favorites(.add(download.gallery, slot: 2))) {
            $0.favorites.inFlightGIDs = ["5001"]
        }
        await store.receive({ action in
            if case .favorites(.addDone(gid: "5001", slot: 2, .success)) = action { return true }
            return false
        }) {
            $0.favorites.inFlightGIDs = []
            $0.favorites.$favoriteMarks.withLock({ $0["5001"] = .favorited(2) })
        }
        await store.receive(\.favorites.delegate.didAdd)
        #expect(store.state.downloads == [download])
        #expect(store.state.downloads.first?.manifest == originalManifest)

        // Move uses POST favorites.php (`moveFavorites`), never `addFavorite`.
        await store.send(.favorites(.move(gids: ["5001"], slot: 4))) {
            $0.favorites.inFlightGIDs = ["5001"]
        }
        await store.receive({ action in
            if case .favorites(.moveDone(gids: ["5001"], slot: 4, .success)) = action { return true }
            return false
        }) {
            $0.favorites.inFlightGIDs = []
            $0.favorites.$favoriteMarks.withLock({ $0["5001"] = .favorited(4) })
        }
        await store.receive(\.favorites.delegate.didMove)
        #expect(store.state.downloads == [download])
        #expect(store.state.downloads.first?.manifest == originalManifest)

        // Remove acts directly on GID without loading gallery detail (FAV-06).
        await store.send(.favorites(.remove(gids: ["5001"]))) {
            $0.favorites.inFlightGIDs = ["5001"]
        }
        await store.receive({ action in
            if case .favorites(.removeDone(gids: ["5001"], .success)) = action { return true }
            return false
        }) {
            $0.favorites.inFlightGIDs = []
            $0.favorites.$favoriteMarks.withLock({ $0["5001"] = .notFavorited })
        }
        await store.receive(\.favorites.delegate.didRemove)
        await store.finish()

        #expect(addCalls.value == [AddCall(host: .ehentai, gid: "5001", token: "token", slot: 2)])
        #expect(moveCalls.value == [MoveCall(host: .ehentai, gids: ["5001"], slot: 4)])
        #expect(removeCalls.value == [RemoveCall(host: .ehentai, gids: ["5001"])])
        #expect(haptics.value == [.success, .success, .success])
        #expect(store.state.downloads == [download])
        #expect(store.state.downloads.first?.manifest == originalManifest)
    }

    @MainActor
    @Test(arguments: [FavoriteMutationKind.add, .changeCategory, .remove])
    func failedActionLeavesStateUnchangedPlaysErrorHapticAndOpensErrorInfo(
        kind: FavoriteMutationKind
    ) async throws {
        let download = sampleDownload(
            gid: "5002",
            title: "Failed Favorites Sample",
            status: .completed,
            completedPageCount: 2
        )
        let initialMarks: [String: FavoriteMark] = kind == .add ? [:] : ["5002": .favorited(1)]
        let haptics = LockIsolated<[HapticNotification]>([])
        let expectedToast = AppAlertState<Never>.favoritesFailure(kind, gid: "5002", error: .networkingFailed)

        let store = makeStore(
            download: download,
            initialMarks: initialMarks,
            favoritesClient: .failing(.networkingFailed),
            haptics: haptics
        )

        switch kind {
        case .add:
            await store.send(.favorites(.add(download.gallery, slot: 2))) {
                $0.favorites.inFlightGIDs = ["5002"]
            }
            await store.receive({ action in
                if case .favorites(.addDone(gid: "5002", slot: 2, .failure(.networkingFailed))) = action {
                    return true
                }
                return false
            }) {
                $0.favorites.inFlightGIDs = []
                $0.favorites.toast = expectedToast
            }
        case .changeCategory:
            await store.send(.favorites(.move(gids: ["5002"], slot: 4))) {
                $0.favorites.inFlightGIDs = ["5002"]
            }
            await store.receive({ action in
                if case .favorites(.moveDone(gids: ["5002"], slot: 4, .failure(.networkingFailed))) = action {
                    return true
                }
                return false
            }) {
                $0.favorites.inFlightGIDs = []
                $0.favorites.toast = expectedToast
            }
        case .remove:
            await store.send(.favorites(.remove(gids: ["5002"]))) {
                $0.favorites.inFlightGIDs = ["5002"]
            }
            await store.receive({ action in
                if case .favorites(.removeDone(gids: ["5002"], .failure(.networkingFailed))) = action {
                    return true
                }
                return false
            }) {
                $0.favorites.inFlightGIDs = []
                $0.favorites.toast = expectedToast
            }
        }

        #expect(store.state.favorites.favoriteMarks == initialMarks)
        #expect(store.state.downloads == [download])
        #expect(haptics.value == [.error])

        let errorInfo = try #require(store.state.favorites.toast?.errorInfo)
        await store.send(.favorites(.presentErrorInfo(errorInfo))) {
            $0.favorites.destination = .errorInfo(errorInfo)
        }
        await store.finish()
    }

    @MainActor
    @Test
    func openCategoryPickerIgnoresSignedOutAndMatchesLiveMarksWhenSignedIn() async {
        let download = sampleDownload(
            gid: "5003",
            title: "Picker Routing Sample",
            status: .completed,
            completedPageCount: 2
        )

        let signedOutStore = makeStore(
            download: download,
            initialMarks: ["5003": .favorited(2)],
            cookieClient: .noop
        )
        await signedOutStore.send(.favorites(.openCategoryPicker(download.gallery)))
        #expect(signedOutStore.state.favorites.destination == nil)
        await signedOutStore.finish()

        let signedInStore = makeStore(
            download: download,
            initialMarks: ["5003": .favorited(2)],
            cookieClient: .previewLoggedIn
        )
        let expectedEffective = signedInStore.state.favorites.effectiveGallery(download.gallery)
        await signedInStore.send(.favorites(.openCategoryPicker(download.gallery))) {
            $0.favorites.destination = .categoryPicker(
                .init(gallery: expectedEffective, behavior: .changeDisablingCurrent(2))
            )
        }
        await signedInStore.finish()
    }

    @MainActor
    @Test
    func appReducerForwardsDownloadsFavoritesDelegatesToFavoritesReducer() async {
        let storage = InMemoryStorage()
        let user = User(favoriteCategories: [1: "Read Later", 3: "Artbooks"])
        let galleryA = Gallery(
            gid: "6001",
            token: "tok6001",
            title: "Downloaded Favorited A",
            rating: 4.5,
            tags: [],
            category: .doujinshi,
            pageCount: 20,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil,
            favoriteTagIndex: 1,
            favoriteTagName: "Read Later"
        )
        let galleryB = Gallery(
            gid: "6002",
            token: "tok6002",
            title: "Other Favorited B",
            rating: 4.0,
            tags: [],
            category: .doujinshi,
            pageCount: 16,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil,
            favoriteTagIndex: 1,
            favoriteTagName: "Read Later"
        )
        let targetGallery = Gallery(
            gid: "6003",
            token: "tok6003",
            title: "Target Category C",
            rating: 5.0,
            tags: [],
            category: .doujinshi,
            pageCount: 30,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil,
            favoriteTagIndex: 3,
            favoriteTagName: "Artbooks"
        )

        var state = withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            @Shared(.user) var sharedUser
            $sharedUser.withLock({ $0 = user })
            return AppReducer.State()
        }
        state.favoritesState.favoritesIndex = 1
        state.favoritesState.rawGalleries[-1] = [galleryA, galleryB]
        state.favoritesState.rawGalleries[1] = [galleryA, galleryB]
        state.favoritesState.rawGalleries[3] = [targetGallery]
        state.favoritesState.rawPageNumber[-1] = PageNumber()
        state.favoritesState.rawPageNumber[1] = PageNumber()
        state.favoritesState.rawPageNumber[3] = PageNumber()
        state.favoritesState.rawLoadingState[-1] = .idle
        state.favoritesState.rawLoadingState[1] = .idle
        state.favoritesState.rawLoadingState[3] = .idle

        let store = TestStore(initialState: state, reducer: AppReducer.init) {
            $0.defaultInMemoryStorage = storage
        }

        // Move from Downloads updates All (-1), removes from source (1), and invalidates target (3).
        var movedGalleryA = galleryA
        movedGalleryA.favoriteTagIndex = 3
        movedGalleryA.favoriteTagName = "Artbooks"
        await store.send(.downloads(.favorites(.delegate(.didMove(gids: ["6001"], slot: 3)))))
        await store.receive(\.favorites.externalFavoritesMoved) {
            $0.favoritesState.rawGalleries[-1] = [movedGalleryA, galleryB]
            $0.favoritesState.rawGalleries[1] = [galleryB]
            $0.favoritesState.rawGalleries.removeValue(forKey: 3)
            $0.favoritesState.rawPageNumber.removeValue(forKey: 3)
            $0.favoritesState.rawLoadingState.removeValue(forKey: 3)
        }

        // Remove from Downloads removes immediately from cached All (-1).
        await store.send(.downloads(.favorites(.delegate(.didRemove(gids: ["6001"])))))
        await store.receive(\.favorites.externalFavoritesRemoved) {
            $0.favoritesState.rawGalleries[-1] = [galleryB]
        }

        // Add from Downloads invalidates All (-1) and target category (1).
        await store.send(.downloads(.favorites(.delegate(.didAdd(gid: "6009", slot: 1)))))
        await store.receive(\.favorites.externalFavoriteAdded) {
            $0.favoritesState.rawGalleries.removeValue(forKey: -1)
            $0.favoritesState.rawPageNumber.removeValue(forKey: -1)
            $0.favoritesState.rawLoadingState.removeValue(forKey: -1)
            $0.favoritesState.rawGalleries.removeValue(forKey: 1)
            $0.favoritesState.rawPageNumber.removeValue(forKey: 1)
            $0.favoritesState.rawLoadingState.removeValue(forKey: 1)
        }
        await store.finish()
    }
}
