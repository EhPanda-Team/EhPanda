import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import Foundation
import GalleryClient
import HapticsClient
import NetworkingFeature
@testable import SearchFeature
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct SearchFilteringTests {
    private static func gallery(_ title: String, uploader: String = "uploader") -> Gallery {
        Gallery(
            gid: UUID().uuidString, token: "", title: title, rating: 4, tags: [], category: .doujinshi,
            uploader: uploader, pageCount: 20, postedDate: .distantPast, coverURL: nil, galleryURL: nil
        )
    }

    private static func page(_ galleries: [Gallery], next cursor: String?) -> GalleriesResult {
        GalleriesResult(pageNumber: PageNumber(nextCursor: cursor), galleries: galleries)
    }

    private static func storeRules(_ rules: [SiteFilterRule]) {
        @Shared(.siteFilterRules) var siteFilterRules
        $siteFilterRules.withLock({ $0 = SiteFilterRules(rules: rules) })
    }

    @MainActor
    private static func makeStore(
        _ state: SearchReducer.State = SearchReducer.State(keyword: "uploader:jnto"),
        pages: [String: GalleriesResult] = [:],
        requested: LockIsolated<[String]> = LockIsolated([])
    ) -> TestStoreOf<SearchReducer> {
        var client = GalleryClient.unimplemented
        client.fetchMoreSearchGalleries = { _, _, _, cursor throws(AppError) in
            requested.withValue({ $0.append(cursor) })
            guard let page = pages[cursor] else { throw AppError.notFound }
            return page
        }
        let store = TestStore(initialState: state, reducer: SearchReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.downloadClient = .noop
            $0.hapticsClient = .noop
            $0.galleryClient = client
        }
        store.exhaustivity = .off
        return store
    }

    @MainActor
    @Test
    func aSearchForABlockedUploaderShowsTheFilteredEmptyViewInsteadOfNotFound() async throws {
        let rule = try #require(SiteFilterRule(kind: .uploader, value: "jnto"))
        Self.storeRules([rule])
        let store = Self.makeStore()

        await store.send(.fetchGalleriesDone(.success(Self.page(
            [Self.gallery("One", uploader: "JnTo"), Self.gallery("Two", uploader: "jnto")], next: nil
        ))))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(store.state.visibleGalleries.isEmpty)
        #expect(store.state.loadingState == .idle)
        #expect(store.state.filteredEmptyState == .endOfList)
    }

    @MainActor
    @Test
    func aMixedPageShowsOnlyTheGalleriesTheRulesLeave() async throws {
        let rule = try #require(SiteFilterRule(kind: .titleKeyword, value: "spoiler"))
        Self.storeRules([rule])
        let kept = Self.gallery("Kept")
        let store = Self.makeStore()

        await store.send(.fetchGalleriesDone(.success(Self.page([Self.gallery("Big Spoiler"), kept], next: nil))))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(store.state.visibleGalleries == [kept])
        #expect(store.state.filteredEmptyState == nil)
    }

    @MainActor
    @Test
    func hiddenPagesGoOnUpToTheCapAndLoadMoreResets() async throws {
        let rule = try #require(SiteFilterRule(kind: .titleKeyword, value: "hidden"))
        Self.storeRules([rule])
        let visible = Self.gallery("Visible")
        var pages = [String: GalleriesResult]()
        for index in 1...5 {
            pages[String(index)] = Self.page([Self.gallery("hidden \(index)")], next: String(index + 1))
        }
        pages["6"] = Self.page([visible], next: nil)
        let requested = LockIsolated<[String]>([])
        var state = SearchReducer.State(keyword: "anything")
        state.loadingState = .loading
        let store = Self.makeStore(state, pages: pages, requested: requested)

        await store.send(.fetchGalleriesDone(.success(Self.page([Self.gallery("hidden 0")], next: "1"))))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(requested.value == ["1", "2", "3", "4", "5"])
        #expect(store.state.filteredEmptyState == .moreAvailable)

        await store.send(.loadMoreTapped)
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(requested.value == ["1", "2", "3", "4", "5", "6"])
        #expect(store.state.visibleGalleries == [visible])
        #expect(store.state.skip == SiteListSkip())
    }

    @MainActor
    @Test
    func anAllHiddenDateSeekResultCountsAsAFirstPage() async throws {
        let rule = try #require(SiteFilterRule(kind: .titleKeyword, value: "hidden"))
        Self.storeRules([rule])
        let visible = Self.gallery("Visible")
        let requested = LockIsolated<[String]>([])
        var state = SearchReducer.State(keyword: "anything")
        state.loadingState = .loading
        let store = Self.makeStore(state, pages: ["2": Self.page([visible], next: nil)], requested: requested)

        await store.send(.performDateSeekDone(.success(Self.page([Self.gallery("hidden 1")], next: "2"))))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(requested.value == ["2"])
        #expect(store.state.visibleGalleries == [visible])
        #expect(store.state.loadingState == .idle)
    }

    @MainActor
    @Test
    func aRuleChangeRefiltersTheResultsWithoutFetching() async throws {
        let first = Self.gallery("First", uploader: "alpha")
        let second = Self.gallery("Second", uploader: "beta")
        let requested = LockIsolated<[String]>([])
        var state = SearchReducer.State(keyword: "anything")
        state.galleries = [first, second]
        let store = Self.makeStore(state, requested: requested)

        let rule = try #require(SiteFilterRule(kind: .uploader, value: "beta"))
        Self.storeRules([rule])
        #expect(store.state.visibleGalleries == [first])

        Self.storeRules([])
        #expect(store.state.visibleGalleries == [first, second])
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(requested.value.isEmpty)
    }
}
