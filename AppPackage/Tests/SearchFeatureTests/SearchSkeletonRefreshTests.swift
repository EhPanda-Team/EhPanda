import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import Foundation
import GalleryClient
import HapticsClient
import ImageSearchClient
import NetworkingFeature
@testable import SearchFeature
import Synchronization
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct SearchSkeletonRefreshTests {
    private static let sampleHash = "0123456789abcdef0123456789abcdef01234567"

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
    func initialKeywordSearchStartsEmptyAndLoadingThenPreservesRowsOnRefresh() async {
        let initialGate = AsyncStream<Void>.makeStream()
        let refreshGate = AsyncStream<Void>.makeStream()
        let fetchCount = Mutex(0)
        let initialGallery = Self.makeGallery(gid: "101")
        let refreshedGallery = Self.makeGallery(gid: "102")

        var galleryClient = GalleryClient.unimplemented
        galleryClient.fetchSearchGalleries = { _, keyword, _ in
            #expect(keyword == "artbook")
            let attempt = fetchCount.withLock { count -> Int in
                count += 1
                return count
            }
            if attempt == 1 {
                for await _ in initialGate.stream {
                    break
                }
                return GalleriesResult(pageNumber: PageNumber(), galleries: [initialGallery])
            }
            for await _ in refreshGate.stream {
                break
            }
            return GalleriesResult(pageNumber: PageNumber(), galleries: [refreshedGallery])
        }

        let store = TestStore(
            initialState: SearchReducer.State(keyword: "artbook"),
            reducer: SearchReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.downloadClient = .noop
            $0.galleryClient = galleryClient
            $0.hapticsClient = .noop
        }

        await store.send(.fetchGalleries()) {
            $0.loadingState = .loading
        }
        await store.receive { action in
            guard case .delegate(.searchPerformed("artbook")) = action else {
                return false
            }
            return true
        }
        #expect(store.state.galleries.isEmpty)
        #expect(store.state.visibleGalleries.isEmpty)
        #expect(store.state.loadingState == .loading)

        initialGate.continuation.yield(())
        initialGate.continuation.finish()

        await store.receive(\.fetchGalleriesDone.success) {
            $0.loadingState = .idle
            $0.pageNumber = PageNumber()
            $0.galleries = [initialGallery]
        }

        await store.send(.fetchGalleries()) {
            $0.loadingState = .loading
        }
        await store.receive { action in
            guard case .delegate(.searchPerformed("artbook")) = action else {
                return false
            }
            return true
        }
        #expect(store.state.galleries == [initialGallery])
        #expect(store.state.visibleGalleries == [initialGallery])
        #expect(store.state.loadingState == .loading)

        refreshGate.continuation.yield(())
        refreshGate.continuation.finish()

        await store.receive(\.fetchGalleriesDone.success) {
            $0.loadingState = .idle
            $0.pageNumber = PageNumber()
            $0.galleries = [refreshedGallery]
        }
        await store.finish()
    }

    @MainActor
    @Test
    func stageTwoImageSearchStartsEmptyThenPreservesResultsOnRefresh() async throws {
        let resultURL = try #require(URL(string: "https://e-hentai.org/?f_shash=\(Self.sampleHash)"))
        let nextURL = try #require(
            URL(string: "https://e-hentai.org/?f_shash=fedcba9876543210fedcba9876543210fedcba98")
        )
        let session = ImageSearchSession(
            source: ImageSearchSource(resultURL: resultURL, options: ImageSearchOptions()),
            previewData: Data([0x01])
        )
        let nextSession = ImageSearchSession(
            source: ImageSearchSource(resultURL: nextURL, options: ImageSearchOptions()),
            previewData: Data([0x02])
        )
        let firstGallery = Self.makeGallery(gid: "201")
        let refreshedGallery = Self.makeGallery(gid: "202")
        let newSearchGallery = Self.makeGallery(gid: "203")

        let initialGate = AsyncStream<Void>.makeStream()
        let refreshGate = AsyncStream<Void>.makeStream()
        let newSearchGate = AsyncStream<Void>.makeStream()
        let firstURLFetchCount = Mutex(0)

        var galleryClient = GalleryClient.unimplemented
        galleryClient.fetchImageSearchGalleries = { _, url in
            if url == nextURL {
                for await _ in newSearchGate.stream {
                    break
                }
                return GalleriesResult(pageNumber: PageNumber(), galleries: [newSearchGallery])
            }
            let attempt = firstURLFetchCount.withLock { count -> Int in
                count += 1
                return count
            }
            if attempt == 1 {
                for await _ in initialGate.stream {
                    break
                }
                return GalleriesResult(pageNumber: PageNumber(), galleries: [firstGallery])
            }
            for await _ in refreshGate.stream {
                break
            }
            return GalleriesResult(pageNumber: PageNumber(), galleries: [refreshedGallery])
        }

        let store = TestStore(
            initialState: SearchReducer.State(imageSession: session),
            reducer: SearchReducer.init
        ) {
            $0.analyticsClient = .unimplemented
            $0.cookieClient = .noop
            $0.downloadClient = .noop
            $0.galleryClient = galleryClient
            $0.hapticsClient = .noop
            $0.imageSearchClient = .unimplemented
        }

        await store.send(.fetchGalleries()) {
            $0.loadingState = .loading
        }
        #expect(store.state.visibleGalleries.isEmpty)
        #expect(store.state.loadingState == .loading)

        initialGate.continuation.yield(())
        initialGate.continuation.finish()

        await store.receive(\.fetchGalleriesDone.success) {
            $0.loadingState = .idle
            $0.pageNumber = PageNumber()
            $0.galleries = [firstGallery]
        }

        // Refreshing Stage 2 image search keeps loaded results visible while loading.
        await store.send(.fetchGalleries()) {
            $0.loadingState = .loading
        }
        #expect(store.state.visibleGalleries == [firstGallery])
        #expect(store.state.loadingState == .loading)

        refreshGate.continuation.yield(())
        refreshGate.continuation.finish()

        await store.receive(\.fetchGalleriesDone.success) {
            $0.loadingState = .idle
            $0.pageNumber = PageNumber()
            $0.galleries = [refreshedGallery]
        }

        // Replacing Stage 2 with a new image search clears results for initial Stage 2 skeletons.
        await store.send(.imageSearchButtonTapped) {
            $0.destination = .imageSearch(
                ImageSearchReducer.State(
                    options: session.source.options,
                    previewData: session.previewData
                )
            )
        }
        await store.receive(\.destination.presented.imageSearch.onPresented)
        await store.send(.destination(.presented(.imageSearch(.delegate(.completed(nextSession)))))) {
            $0.destination = nil
            $0.source = .image(nextSession.source)
            $0.imagePreviewData = nextSession.previewData
            $0.galleries = []
        }
        await store.receive(\.fetchGalleries) {
            $0.loadingState = .loading
        }
        #expect(store.state.visibleGalleries.isEmpty)
        #expect(store.state.loadingState == .loading)

        newSearchGate.continuation.yield(())
        newSearchGate.continuation.finish()

        await store.receive(\.fetchGalleriesDone.success) {
            $0.loadingState = .idle
            $0.pageNumber = PageNumber()
            $0.galleries = [newSearchGallery]
        }
        await store.finish()
    }
}
