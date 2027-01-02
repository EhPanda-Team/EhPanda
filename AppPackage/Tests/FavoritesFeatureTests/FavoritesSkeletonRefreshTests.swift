import AppModels
import ComposableArchitecture
import CookieClient
@testable import FavoritesFeature
import Foundation
import GalleryClient
import GalleryFeature
import NetworkingFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct FavoritesSkeletonRefreshTests {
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
    @Test
    func initialUnloadedCategoryStartsEmptyAndLoadingBeforePopulating() async {
        let gate = AsyncStream<Void>.makeStream()
        let fetchedGallery = Self.makeGallery(gid: "101")
        var galleryClient = GalleryClient.unimplemented
        galleryClient.fetchFavoritesGalleries = { _, _, _, _ in
            for await _ in gate.stream {
                break
            }
            return FavoritesGalleriesResult(pageNumber: PageNumber(), galleries: [fetchedGallery])
        }

        let store = TestStore(initialState: FavoritesReducer.State(), reducer: FavoritesReducer.init) {
            $0.cookieClient = .previewLoggedIn
            $0.galleryClient = galleryClient
        }

        await store.send(.fetchGalleries()) {
            $0.rawLoadingState[-1] = .loading
            $0.rawPageNumber[-1] = PageNumber()
        }
        #expect(store.state.galleries == nil)
        #expect(store.state.loadingState == .loading)

        gate.continuation.yield(())
        gate.continuation.finish()

        await store.receive(\.fetchGalleriesDone) {
            $0.rawLoadingState[-1] = .idle
            $0.rawPageNumber[-1] = PageNumber()
            $0.rawGalleries[-1] = [fetchedGallery]
        }
        #expect(store.state.galleries == [fetchedGallery])
        #expect(store.state.loadingState == .idle)
        await store.finish()
    }

    @MainActor
    @Test
    func refreshAndSortOnPopulatedCategoryKeepExistingRowsDuringLoad() async {
        let refreshGate = AsyncStream<Void>.makeStream()
        let sortGate = AsyncStream<Void>.makeStream()
        let initialGallery = Self.makeGallery(gid: "201")
        let refreshedGallery = Self.makeGallery(gid: "202")
        let sortedGallery = Self.makeGallery(gid: "203")

        var galleryClient = GalleryClient.unimplemented
        galleryClient.fetchFavoritesGalleries = { _, _, _, sortOrder in
            if sortOrder == .lastUpdateTime {
                for await _ in sortGate.stream {
                    break
                }
                return FavoritesGalleriesResult(
                    pageNumber: PageNumber(),
                    sortOrder: .lastUpdateTime,
                    galleries: [sortedGallery]
                )
            }
            for await _ in refreshGate.stream {
                break
            }
            return FavoritesGalleriesResult(pageNumber: PageNumber(), galleries: [refreshedGallery])
        }

        var state = FavoritesReducer.State()
        state.sortOrder = .favoritedTime
        state.rawGalleries[-1] = [initialGallery]
        state.rawPageNumber[-1] = PageNumber()
        state.rawLoadingState[-1] = .idle

        let store = TestStore(initialState: state, reducer: FavoritesReducer.init) {
            $0.cookieClient = .previewLoggedIn
            $0.galleryClient = galleryClient
        }

        await store.send(.fetchGalleries()) {
            $0.rawLoadingState[-1] = .loading
        }
        #expect(store.state.rawGalleries[-1] == [initialGallery])
        #expect(store.state.galleries?.isEmpty == false)
        #expect(store.state.loadingState == .loading)

        refreshGate.continuation.yield(())
        refreshGate.continuation.finish()

        await store.receive(\.fetchGalleriesDone) {
            $0.rawLoadingState[-1] = .idle
            $0.rawPageNumber[-1] = PageNumber()
            $0.rawGalleries[-1] = [refreshedGallery]
        }

        await store.send(.selectSortOrder(.lastUpdateTime))
        await store.receive(\.fetchGalleries) {
            $0.rawLoadingState[-1] = .loading
        }
        #expect(store.state.rawGalleries[-1] == [refreshedGallery])
        #expect(store.state.galleries?.isEmpty == false)

        sortGate.continuation.yield(())
        sortGate.continuation.finish()

        await store.receive(\.fetchGalleriesDone) {
            $0.rawLoadingState[-1] = .idle
            $0.rawPageNumber[-1] = PageNumber()
            $0.rawGalleries[-1] = [sortedGallery]
            $0.sortOrder = .lastUpdateTime
        }
        await store.finish()
    }

    @MainActor
    @Test
    func switchingToCachedCategoryKeepsRowsIdleWithoutRefetching() async {
        let cachedGallery = Self.makeGallery(gid: "301")
        var state = FavoritesReducer.State()
        state.favoritesIndex = -1
        state.rawGalleries[-1] = [Self.makeGallery(gid: "300")]
        state.rawLoadingState[-1] = .idle
        state.rawGalleries[2] = [cachedGallery]
        state.rawPageNumber[2] = PageNumber()
        state.rawLoadingState[2] = .idle

        let store = TestStore(initialState: state, reducer: FavoritesReducer.init) {
            $0.cookieClient = .previewLoggedIn
            $0.galleryClient = .unimplemented
        }

        await store.send(.setFavoritesIndex(2)) {
            $0.favoritesIndex = 2
        }
        #expect(store.state.galleries == [cachedGallery])
        #expect(store.state.loadingState == .idle)
        #expect(!store.state.reading.isOpening)
        await store.finish()
    }
}
