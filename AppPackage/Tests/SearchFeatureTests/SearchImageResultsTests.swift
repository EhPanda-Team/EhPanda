import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import FavoritesClient
import Foundation
import GalleryClient
import GalleryFeature
import HapticsClient
import ImageSearchClient
import NetworkingFeature
@testable import SearchFeature
import Sharing
import Synchronization
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct SearchImageResultsTests {
    private static let sampleHash = "0123456789abcdef0123456789abcdef01234567"

    @MainActor
    @Test
    func searchRootCompletingImageSearchPushesImageResultsWithoutAppendingHistory() async throws {
        let resultURL = try #require(URL(string: "https://e-hentai.org/?f_shash=\(Self.sampleHash)"))
        let session = ImageSearchSession(
            source: ImageSearchSource(
                resultURL: resultURL,
                options: ImageSearchOptions(useSimilarityScan: true, onlySearchCovers: false)
            ),
            previewData: Data([0xAA, 0xBB])
        )
        let fetchedURL = Mutex<URL?>(nil)

        var galleryClient = GalleryClient.unimplemented
        galleryClient.fetchImageSearchGalleries = { _, url throws(AppError) in
            fetchedURL.withLock {
                $0 = url
            }
            return GalleriesResult(pageNumber: PageNumber(), galleries: [sampleGallery(id: "101")])
        }

        let store = TestStore(
            initialState: SearchRootReducer.State(),
            reducer: SearchRootReducer.init
        ) {
            $0.analyticsClient = .unimplemented
            $0.cookieClient = .noop
            $0.downloadClient = .noop
            $0.galleryClient = galleryClient
            $0.hapticsClient = .noop
        }
        store.exhaustivity = .off

        await store.send(.imageSearchButtonTapped) {
            $0.destination = .imageSearch(ImageSearchReducer.State())
        }
        await store.send(.destination(.presented(.imageSearch(.delegate(.completed(session))))))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(store.state.destination == nil)
        #expect(store.state.historyKeywords.isEmpty)
        #expect(fetchedURL.withLock({ $0 }) == resultURL)
        if case .search(let resultsState)? = store.state.path.last {
            #expect(resultsState.source == .image(session.source))
            #expect(resultsState.imagePreviewData == session.previewData)
            #expect(!resultsState.canSaveSearch)
        } else {
            Issue.record("Expected pushed SearchReducer in .image mode")
        }
    }

    @MainActor
    @Test
    func imageSearchResultsFetchPaginateAndRefreshWithoutUploadOrAnalytics() async throws {
        let resultURL = try #require(URL(string: "https://e-hentai.org/?f_shash=\(Self.sampleHash)"))
        let session = ImageSearchSession(
            source: ImageSearchSource(resultURL: resultURL, options: ImageSearchOptions()),
            previewData: Data([0x01])
        )
        let firstPageGallery = sampleGallery(id: "101")
        let secondPageGallery = sampleGallery(id: "102")
        let firstFetches = Mutex(0)
        let cursors = Mutex([String]())

        var galleryClient = GalleryClient.unimplemented
        galleryClient.fetchImageSearchGalleries = { _, url throws(AppError) in
            #expect(url == resultURL)
            firstFetches.withLock {
                $0 += 1
            }
            return GalleriesResult(pageNumber: PageNumber(nextCursor: "500"), galleries: [firstPageGallery])
        }
        galleryClient.fetchMoreImageSearchGalleries = { _, url, cursor throws(AppError) in
            #expect(url == resultURL)
            cursors.withLock {
                $0.append(cursor)
            }
            return GalleriesResult(pageNumber: PageNumber(), galleries: [secondPageGallery])
        }

        let store = TestStore(
            initialState: SearchReducer.State(imageSession: session),
            reducer: SearchReducer.init
        ) {
            // AnalyticsClient.unimplemented proves ZERO searchPerformed signals emit for image results.
            $0.analyticsClient = .unimplemented
            $0.cookieClient = .noop
            $0.downloadClient = .noop
            $0.galleryClient = galleryClient
            $0.hapticsClient = .noop
            $0.imageSearchClient = .unimplemented
        }

        await store.send(.onPresented)
        await store.receive(\.observeDownloads)
        await store.receive(\.fetchGalleries) {
            $0.loadingState = .loading
        }
        await store.receive(\.fetchGalleriesDone.success) {
            $0.loadingState = .idle
            $0.pageNumber = PageNumber(nextCursor: "500")
            $0.galleries = [firstPageGallery]
        }

        #expect(!store.state.canSaveSearch)
        #expect(firstFetches.withLock({ $0 }) == 1)

        // Pagination preserves resultURL and cursor.
        await store.send(.fetchMoreGalleries) {
            $0.footerLoadingState = .loading
        }
        await store.receive(\.fetchMoreGalleriesDone.success) {
            $0.footerLoadingState = .idle
            $0.pageNumber = PageNumber()
            $0.galleries = [firstPageGallery, secondPageGallery]
        }
        #expect(cursors.withLock({ $0 }) == ["500"])

        // Pull-to-refresh re-GETs page 1 without invoking ImageSearchClient.upload.
        await store.send(.fetchGalleries()) {
            $0.loadingState = .loading
            $0.galleries = [firstPageGallery, secondPageGallery]
        }
        await store.receive(\.fetchGalleriesDone.success) {
            $0.loadingState = .idle
            $0.pageNumber = PageNumber(nextCursor: "500")
            $0.galleries = [firstPageGallery]
        }
        #expect(firstFetches.withLock({ $0 }) == 2)
    }

    @MainActor
    @Test
    func emptyImageSearchResultsShowDedicatedNoHitsInsteadOfNotFound() async throws {
        let resultURL = try #require(URL(string: "https://e-hentai.org/?f_shash=\(Self.sampleHash)"))
        let session = ImageSearchSession(
            source: ImageSearchSource(resultURL: resultURL, options: ImageSearchOptions())
        )

        var galleryClient = GalleryClient.unimplemented
        galleryClient.fetchImageSearchGalleries = { _, _ throws(AppError) in
            GalleriesResult(pageNumber: PageNumber(), galleries: [])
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
        }

        await store.send(.fetchGalleries()) {
            $0.loadingState = .loading
        }
        await store.receive(\.fetchGalleriesDone.success) {
            $0.loadingState = .idle
            $0.isImageSearchNoHits = true
        }
    }

    @MainActor
    @Test
    func imageResultsPreserveFilterRulesSkipCapAndFavoritesParity() async throws {
        let resultURL = try #require(URL(string: "https://e-hentai.org/?f_shash=\(Self.sampleHash)"))
        let session = ImageSearchSession(
            source: ImageSearchSource(resultURL: resultURL, options: ImageSearchOptions())
        )

        let rule = try #require(SiteFilterRule(kind: .uploader, value: "blocked"))
        @Shared(.siteFilterRules) var siteFilterRules
        $siteFilterRules.withLock {
            $0 = SiteFilterRules(rules: [rule])
        }

        let hiddenGallery = sampleGallery(id: "201", uploader: "blocked")
        let visibleGallery = sampleGallery(id: "202", uploader: "clean")

        var galleryClient = GalleryClient.unimplemented
        galleryClient.fetchImageSearchGalleries = { _, _ throws(AppError) in
            GalleriesResult(pageNumber: PageNumber(nextCursor: "next1"), galleries: [hiddenGallery])
        }
        galleryClient.fetchMoreImageSearchGalleries = { _, _, cursor throws(AppError) in
            #expect(cursor == "next1")
            return GalleriesResult(pageNumber: PageNumber(), galleries: [visibleGallery])
        }

        var favoritesClient = FavoritesClient.unimplemented
        let favoritedSlot = Mutex<Int?>(nil)
        favoritesClient.addFavorite = { _, gid, _, slot throws(AppError) in
            #expect(gid == "202")
            favoritedSlot.withLock {
                $0 = slot
            }
        }

        let store = TestStore(
            initialState: SearchReducer.State(imageSession: session),
            reducer: SearchReducer.init
        ) {
            $0.analyticsClient = .unimplemented
            $0.cookieClient = .noop
            $0.downloadClient = .noop
            $0.favoritesClient = favoritesClient
            $0.galleryClient = galleryClient
            $0.hapticsClient = .noop
        }
        store.exhaustivity = .off

        await store.send(.fetchGalleries())
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(store.state.visibleGalleries == [visibleGallery])

        await store.send(.favorites(.add(visibleGallery, slot: 3)))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(favoritedSlot.withLock({ $0 }) == 3)
        #expect(store.state.favorites.favoriteMarks["202"] == .favorited(3))
    }

    @MainActor
    @Test
    func reSearchingFromImageResultsUpdatesSourceInPlace() async throws {
        let initialURL = try #require(URL(string: "https://e-hentai.org/?f_shash=\(Self.sampleHash)"))
        let updatedHash = "fedcba9876543210fedcba9876543210fedcba98"
        let updatedURL = try #require(URL(string: "https://e-hentai.org/?f_shash=\(updatedHash)"))
        let initialSession = ImageSearchSession(
            source: ImageSearchSource(resultURL: initialURL, options: ImageSearchOptions()),
            previewData: Data([0x01])
        )
        let updatedSession = ImageSearchSession(
            source: ImageSearchSource(
                resultURL: updatedURL,
                options: ImageSearchOptions(useSimilarityScan: false, onlySearchCovers: true)
            ),
            previewData: Data([0x02])
        )
        let fetchedURLs = Mutex([URL]())

        var galleryClient = GalleryClient.unimplemented
        galleryClient.fetchImageSearchGalleries = { _, url throws(AppError) in
            fetchedURLs.withLock {
                $0.append(url)
            }
            return GalleriesResult(pageNumber: PageNumber(), galleries: [sampleGallery(id: "301")])
        }

        let store = TestStore(
            initialState: SearchReducer.State(imageSession: initialSession),
            reducer: SearchReducer.init
        ) {
            $0.analyticsClient = .unimplemented
            $0.cookieClient = .noop
            $0.downloadClient = .noop
            $0.galleryClient = galleryClient
            $0.hapticsClient = .noop
        }
        store.exhaustivity = .off

        await store.send(.imageSearchButtonTapped) {
            $0.destination = .imageSearch(
                ImageSearchReducer.State(
                    options: initialSession.source.options,
                    previewData: initialSession.previewData
                )
            )
        }
        await store.send(.destination(.presented(.imageSearch(.delegate(.completed(updatedSession))))))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(store.state.destination == nil)
        #expect(store.state.source == .image(updatedSession.source))
        #expect(store.state.imagePreviewData == updatedSession.previewData)
        #expect(fetchedURLs.withLock({ $0 }) == [updatedURL])
    }

    private func sampleGallery(id: String, uploader: String = "uploader") -> Gallery {
        Gallery(
            gid: id,
            token: "token-\(id)",
            title: "Gallery \(id)",
            rating: 4,
            tags: [],
            category: .doujinshi,
            uploader: uploader,
            pageCount: 15,
            postedDate: .distantPast,
            coverURL: nil,
            galleryURL: nil
        )
    }
}
