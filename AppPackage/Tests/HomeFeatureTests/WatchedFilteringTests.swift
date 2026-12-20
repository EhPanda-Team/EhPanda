import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import Foundation
import GalleryClient
import HapticsClient
@testable import HomeFeature
import NetworkingFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct WatchedFilteringTests {
    @MainActor
    private static func makeStore(
        _ state: WatchedReducer.State = WatchedReducer.State(),
        pages: [String: GalleriesResult] = [:],
        requested: LockIsolated<[String]> = LockIsolated([]),
        cookieClient: CookieClient = .testing(memberID: "fixture", passHash: "fixture")
    ) -> TestStoreOf<WatchedReducer> {
        let store = TestStore(initialState: state, reducer: WatchedReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = cookieClient
            $0.downloadClient = .noop
            $0.hapticsClient = .noop
            $0.galleryClient = .cursorPages(pages, recordingInto: requested)
        }
        store.exhaustivity = .off
        return store
    }

    @MainActor
    @Test
    func aRuleHidesWatchedGalleriesAndAnAllHiddenFirstPageGoesOn() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.uploader, "blocked")])
        let blocked = SiteFilterFixture.gallery("Blocked", uploader: "blocked")
        let visible = SiteFilterFixture.gallery("Visible")
        let requested = LockIsolated<[String]>([])
        var state = WatchedReducer.State()
        state.loadingState = .loading
        let store = Self.makeStore(
            state, pages: ["2": SiteFilterFixture.page([blocked, visible], next: "3")], requested: requested
        )

        await store.send(.fetchGalleriesDone(.success(SiteFilterFixture.page(
            [SiteFilterFixture.gallery("Also Blocked", uploader: "Blocked")], next: "2"
        ))))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(requested.value == ["2"])
        #expect(store.state.galleries.count == 3)
        #expect(store.state.visibleGalleries == [visible])
        #expect(store.state.loadingState == .idle)
        #expect(store.state.skip == SiteListSkip())
    }

    @MainActor
    @Test
    func hiddenLaterPagesStopAtTheCapAndLoadMoreGoesOn() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "hidden")])
        let shown = SiteFilterFixture.gallery("Shown")
        let more = SiteFilterFixture.gallery("More")
        let requested = LockIsolated<[String]>([])
        var pages = SiteFilterFixture.hiddenChain(
            from: 1, through: 6, then: SiteFilterFixture.page([SiteFilterFixture.gallery("hidden 6")], next: "7")
        )
        pages["7"] = SiteFilterFixture.page([more], next: nil)
        var state = WatchedReducer.State()
        state.galleries = [shown]
        state.pageNumber = PageNumber(nextCursor: "1")
        let store = Self.makeStore(state, pages: pages, requested: requested)

        await store.send(.fetchMoreGalleries)
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(requested.value == ["1", "2", "3", "4", "5", "6"])
        #expect(store.state.skip.isCapped)
        #expect(store.state.loadingState == .idle)
        #expect(store.state.footerLoadingState == .idle)
        #expect(store.state.filteredEmptyState == nil)
        #expect(store.state.visibleGalleries == [shown])

        await store.send(.loadMoreTapped)
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(requested.value == ["1", "2", "3", "4", "5", "6", "7"])
        #expect(store.state.skip == SiteListSkip())
        #expect(store.state.visibleGalleries == [shown, more])
    }

    @MainActor
    @Test
    func anAllHiddenDateSeekResultGoesOnAndAnEmptyOneKeepsNotFound() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "hidden")])
        let visible = SiteFilterFixture.gallery("Visible")
        let requested = LockIsolated<[String]>([])
        var state = WatchedReducer.State()
        state.loadingState = .loading
        let store = Self.makeStore(
            state, pages: ["2": SiteFilterFixture.page([visible], next: nil)], requested: requested
        )

        await store.send(.performDateSeekDone(.success(SiteFilterFixture.page(
            [SiteFilterFixture.gallery("hidden 1")], next: "2"
        ))))
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(requested.value == ["2"])
        #expect(store.state.visibleGalleries == [visible])

        await store.send(.performDateSeekDone(.success(SiteFilterFixture.page([], next: nil))))
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(store.state.loadingState == .failed(.notFound))
    }

    @MainActor
    @Test
    func aLiveRuleChangeRefiltersWatchedWithoutFetching() async throws {
        let first = SiteFilterFixture.gallery("First", tags: [SiteFilterFixture.tag("parody", "series")])
        let second = SiteFilterFixture.gallery("Second")
        let requested = LockIsolated<[String]>([])
        var state = WatchedReducer.State()
        state.galleries = [first, second]
        let store = Self.makeStore(state, requested: requested)

        try SiteFilterFixture.store([SiteFilterFixture.rule(.namespace, "parody")])
        #expect(store.state.visibleGalleries == [second])

        try SiteFilterFixture.store([
            SiteFilterFixture.rule(.namespace, "parody"), SiteFilterFixture.rule(.titleKeyword, "second")
        ])
        #expect(store.state.visibleGalleries.isEmpty)
        #expect(store.state.filteredEmptyState == .endOfList)

        SiteFilterFixture.store([])
        #expect(store.state.visibleGalleries == [first, second])
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(requested.value.isEmpty)
    }
}
