import AppModels
import ComposableArchitecture
@testable import FavoritesFeature
import Foundation
import GalleryClient
import GalleryFeature
import NetworkingFeature
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct FavoritesCacheMutationTests {
    private func makeGallery(
        gid: String,
        favoriteTagIndex: Int? = 1,
        favoriteTagName: String? = "Read Later"
    ) -> Gallery {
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
            galleryURL: nil,
            favoriteTagIndex: favoriteTagIndex,
            favoriteTagName: favoriteTagName
        )
    }

    @MainActor
    @Test
    func removeDropsFromAllCategoriesAndComputesNextPreviousAndEmptyFocusTargets() async {
        let storage = InMemoryStorage()
        let gallery1 = makeGallery(gid: "101", favoriteTagIndex: 1)
        let gallery2 = makeGallery(gid: "102", favoriteTagIndex: 1)
        let gallery3 = makeGallery(gid: "103", favoriteTagIndex: 1)

        var state = withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            FavoritesReducer.State()
        }
        state.favoritesIndex = 1
        state.rawGalleries[-1] = [gallery1, gallery2, gallery3]
        state.rawGalleries[1] = [gallery1, gallery2, gallery3]
        state.rawPageNumber[-1] = PageNumber()
        state.rawPageNumber[1] = PageNumber()
        state.rawLoadingState[-1] = .idle
        state.rawLoadingState[1] = .idle

        let store = TestStore(initialState: state, reducer: FavoritesReducer.init) {
            $0.defaultInMemoryStorage = storage
        }

        // Removing the first item focuses the next remaining gallery (`102`).
        await store.send(.favorites(.delegate(.didRemove(gids: ["101"])))) {
            $0.rawGalleries[-1] = [gallery2, gallery3]
            $0.rawGalleries[1] = [gallery2, gallery3]
            $0.pendingVoiceOverFocus = .gallery("102")
        }
        await store.send(.clearPendingVoiceOverFocus) {
            $0.pendingVoiceOverFocus = nil
        }

        // Removing the last item (`103`) focuses the previous remaining gallery (`102`).
        await store.send(.favorites(.delegate(.didRemove(gids: ["103"])))) {
            $0.rawGalleries[-1] = [gallery2]
            $0.rawGalleries[1] = [gallery2]
            $0.pendingVoiceOverFocus = .gallery("102")
        }
        await store.send(.clearPendingVoiceOverFocus) {
            $0.pendingVoiceOverFocus = nil
        }

        // Removing the final remaining item marks emptyFavoritesIndices and sets focus target to `.empty`.
        await store.send(.favorites(.delegate(.didRemove(gids: ["102"])))) {
            $0.rawGalleries[-1] = []
            $0.rawGalleries[1] = []
            $0.emptyFavoritesIndices = [-1, 1]
            $0.pendingVoiceOverFocus = .empty
        }
        await store.finish()
        #expect(store.state.isEmpty)
    }

    @MainActor
    @Test
    func removeEmptyingVisibleCategoryWithNextPageTriggersFetchMoreGalleries() async {
        let storage = InMemoryStorage()
        let gallery1 = makeGallery(gid: "201", favoriteTagIndex: 2)
        let nextGallery = makeGallery(gid: "202", favoriteTagIndex: 2)

        let (stream, continuation) = AsyncStream<Void>.makeStream()
        var galleryClient = GalleryClient.unimplemented
        galleryClient.fetchMoreFavoritesGalleries = { _, _, _, _ in
            for await _ in stream {
                break
            }
            return FavoritesGalleriesResult(pageNumber: PageNumber(), galleries: [nextGallery])
        }

        var state = withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            FavoritesReducer.State()
        }
        state.favoritesIndex = 2
        state.rawGalleries[2] = [gallery1]
        state.rawPageNumber[2] = PageNumber(nextCursor: "201-999")
        state.rawLoadingState[2] = .idle

        let store = TestStore(initialState: state, reducer: FavoritesReducer.init) {
            $0.defaultInMemoryStorage = storage
            $0.galleryClient = galleryClient
        }

        await store.send(.favorites(.delegate(.didRemove(gids: ["201"])))) {
            $0.rawGalleries[2] = []
            $0.pendingVoiceOverFocus = .empty
        }
        await store.receive(\.fetchMoreGalleries) {
            $0.rawFooterLoadingState[2] = .loading
        }
        continuation.yield(())
        continuation.finish()
        await store.receive(\.fetchMoreGalleriesDone) {
            $0.rawFooterLoadingState[2] = .idle
            $0.rawPageNumber[2] = PageNumber()
            $0.rawGalleries[2] = [nextGallery]
            $0.favorites.$favoriteMarks.withLock({ $0["202"] = .favorited(2) })
        }
        await store.finish()
    }

    @MainActor
    @Test
    func moveRemovesFromSpecificCategoryKeepsInAllWithUpdatedSlotAndInvalidatesTargetCache() async {
        let storage = InMemoryStorage()
        let user = User(favoriteCategories: [1: "Read Later", 4: "Artbooks"])
        let gallery1 = makeGallery(gid: "301", favoriteTagIndex: 1, favoriteTagName: "Read Later")
        let gallery2 = makeGallery(gid: "302", favoriteTagIndex: 1, favoriteTagName: "Read Later")
        let targetCached = makeGallery(gid: "399", favoriteTagIndex: 4, favoriteTagName: "Artbooks")

        var state = withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            @Shared(.user) var sharedUser
            $sharedUser.withLock({ $0 = user })
            return FavoritesReducer.State()
        }
        state.favoritesIndex = 1
        state.rawGalleries[-1] = [gallery1, gallery2]
        state.rawGalleries[1] = [gallery1, gallery2]
        state.rawGalleries[4] = [targetCached]
        state.rawPageNumber[-1] = PageNumber()
        state.rawPageNumber[1] = PageNumber()
        state.rawPageNumber[4] = PageNumber(nextCursor: "399-100")
        state.rawLoadingState[4] = .idle
        state.rawFooterLoadingState[4] = .idle
        state.emptyFavoritesIndices = [4]

        let store = TestStore(initialState: state, reducer: FavoritesReducer.init) {
            $0.defaultInMemoryStorage = storage
        }

        var movedGallery1 = gallery1
        movedGallery1.favoriteTagIndex = 4
        movedGallery1.favoriteTagName = "Artbooks"

        await store.send(.favorites(.delegate(.didMove(gids: ["301"], slot: 4)))) {
            $0.rawGalleries[-1] = [movedGallery1, gallery2]
            $0.rawGalleries[1] = [gallery2]
            $0.rawGalleries.removeValue(forKey: 4)
            $0.rawPageNumber.removeValue(forKey: 4)
            $0.rawLoadingState.removeValue(forKey: 4)
            $0.rawFooterLoadingState.removeValue(forKey: 4)
            $0.emptyFavoritesIndices = []
            $0.pendingVoiceOverFocus = .gallery("302")
        }
        await store.finish()
    }

    @MainActor
    @Test
    func moveEmptyingVisibleSpecificCategoryWithNextPageTriggersFetchMoreGalleries() async {
        let storage = InMemoryStorage()
        let gallery1 = makeGallery(gid: "401", favoriteTagIndex: 1)
        let nextGallery = makeGallery(gid: "402", favoriteTagIndex: 1)

        let (stream, continuation) = AsyncStream<Void>.makeStream()
        var galleryClient = GalleryClient.unimplemented
        galleryClient.fetchMoreFavoritesGalleries = { _, _, _, _ in
            for await _ in stream {
                break
            }
            return FavoritesGalleriesResult(pageNumber: PageNumber(), galleries: [nextGallery])
        }

        var state = withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            FavoritesReducer.State()
        }
        state.favoritesIndex = 1
        state.rawGalleries[1] = [gallery1]
        state.rawPageNumber[1] = PageNumber(nextCursor: "401-123")
        state.rawLoadingState[1] = .idle

        let store = TestStore(initialState: state, reducer: FavoritesReducer.init) {
            $0.defaultInMemoryStorage = storage
            $0.galleryClient = galleryClient
        }

        await store.send(.favorites(.delegate(.didMove(gids: ["401"], slot: 5)))) {
            $0.rawGalleries[1] = []
            $0.pendingVoiceOverFocus = .empty
        }
        await store.receive(\.fetchMoreGalleries) {
            $0.rawFooterLoadingState[1] = .loading
        }
        continuation.yield(())
        continuation.finish()
        await store.receive(\.fetchMoreGalleriesDone) {
            $0.rawFooterLoadingState[1] = .idle
            $0.rawPageNumber[1] = PageNumber()
            $0.rawGalleries[1] = [nextGallery]
            $0.favorites.$favoriteMarks.withLock({ $0["402"] = .favorited(1) })
        }
        await store.finish()
    }

    @MainActor
    @Test
    func externalCrossSurfaceMutationsApplyCacheRulesWithoutSettingVoiceOverFocus() async {
        let storage = InMemoryStorage()
        let user = User(favoriteCategories: [2: "Manga", 6: "Doujin"])
        let gallery1 = makeGallery(gid: "501", favoriteTagIndex: 2, favoriteTagName: "Manga")
        let gallery2 = makeGallery(gid: "502", favoriteTagIndex: 2, favoriteTagName: "Manga")

        var state = withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            @Shared(.user) var sharedUser
            $sharedUser.withLock({ $0 = user })
            return FavoritesReducer.State()
        }
        state.favoritesIndex = 2
        state.rawGalleries[-1] = [gallery1, gallery2]
        state.rawGalleries[2] = [gallery1, gallery2]
        state.rawGalleries[6] = []
        state.emptyFavoritesIndices = [6]

        let store = TestStore(initialState: state, reducer: FavoritesReducer.init) {
            $0.defaultInMemoryStorage = storage
        }

        var movedGallery1 = gallery1
        movedGallery1.favoriteTagIndex = 6
        movedGallery1.favoriteTagName = "Doujin"

        await store.send(.externalFavoritesMoved(["501"], slot: 6)) {
            $0.rawGalleries[-1] = [movedGallery1, gallery2]
            $0.rawGalleries[2] = [gallery2]
            $0.rawGalleries.removeValue(forKey: 6)
            $0.emptyFavoritesIndices = []
        }

        await store.send(.externalFavoritesRemoved(["502"])) {
            $0.rawGalleries[-1] = [movedGallery1]
            $0.rawGalleries[2] = []
            $0.emptyFavoritesIndices = [2]
        }

        await store.send(.externalFavoriteAdded(slot: 2)) {
            $0.rawGalleries.removeValue(forKey: -1)
            $0.rawGalleries.removeValue(forKey: 2)
            $0.emptyFavoritesIndices = []
        }
        await store.finish()
        #expect(store.state.pendingVoiceOverFocus == nil)
    }

    @MainActor
    @Test(arguments: [
        (removed: ["101", "103"], focus: FavoritesReducer.VoiceOverFocusTarget.gallery("102")),
        (removed: ["103", "104"], focus: .gallery("102")),
        (removed: ["102", "103"], focus: .gallery("104")),
        (removed: ["101", "102", "103", "104"], focus: .empty)
    ])
    func removingSeveralFocusesTheNextRemainingGallery(
        removed: [String],
        focus: FavoritesReducer.VoiceOverFocusTarget
    ) async {
        for favoritesIndex in [-1, 1] {
            var state = FavoritesReducer.State()
            state.favoritesIndex = favoritesIndex
            state.rawGalleries[favoritesIndex] = ["101", "102", "103", "104"].map({ makeGallery(gid: $0) })
            let store = TestStore(initialState: state, reducer: FavoritesReducer.init)
            store.exhaustivity = .off

            await store.send(.favorites(.delegate(.didRemove(gids: removed))))

            #expect(store.state.pendingVoiceOverFocus == focus)
        }
    }
}
