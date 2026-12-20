import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import Foundation
import GalleryClient
import HapticsClient
@testable import HomeFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct ToplistsFilteringTests {
    @MainActor
    private static func makeStore(
        _ state: ToplistsReducer.State,
        pages: [Int: [Gallery]] = [:],
        maximum: Int = 10,
        requested: LockIsolated<[Int]> = LockIsolated([])
    ) -> TestStoreOf<ToplistsReducer> {
        let answer: @Sendable (Int) throws(AppError) -> (pageNumber: PageNumber, galleries: [Gallery]) = { page in
            requested.withValue({ $0.append(page) })
            guard let galleries = pages[page] else { throw AppError.notFound }
            return (pageNumber: PageNumber(current: page, maximum: maximum), galleries: galleries)
        }
        var client = GalleryClient.unimplemented
        client.fetchToplistsGalleries = { _, _, page throws(AppError) in try answer(page ?? 0) }
        client.fetchMoreToplistsGalleries = { _, _, page throws(AppError) in try answer(page) }
        let store = TestStore(initialState: state, reducer: ToplistsReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.hapticsClient = .noop
            $0.galleryClient = client
        }
        store.exhaustivity = .off
        return store
    }

    private static func hiddenPages(_ range: ClosedRange<Int>) -> [Int: [Gallery]] {
        Dictionary(uniqueKeysWithValues: range.map({ ($0, [SiteFilterFixture.gallery("hidden \($0)")]) }))
    }

    private static func cappedSkip() -> SiteListSkip {
        var skip = SiteListSkip()
        for page in 0...SiteListSkip.maximumHiddenPages {
            _ = skip.nextPage(
                addedRawCount: 1,
                addedVisibleCount: 0,
                pageNumber: PageNumber(current: page + 1, maximum: 10),
                previous: PageNumber(current: page, maximum: 10)
            )
        }
        return skip
    }

    @MainActor
    @Test
    func aRuleHidesGalleriesInEveryPeriodFromItsOwnList() throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.uploader, "hobohobo")])
        let shownYesterday = SiteFilterFixture.gallery("Yesterday")
        let shownAllTime = SiteFilterFixture.gallery("All Time")
        var state = ToplistsReducer.State()
        state.rawGalleries[.yesterday] = [SiteFilterFixture.gallery("Hidden", uploader: "hobohobo"), shownYesterday]
        state.rawGalleries[.allTime] = [SiteFilterFixture.gallery("Hidden", uploader: "HoboHobo"), shownAllTime]

        #expect(state.visibleGalleries(for: .yesterday) == [shownYesterday])
        #expect(state.visibleGalleries(for: .allTime) == [shownAllTime])
        #expect(state.displayedGalleries == [shownYesterday])
    }

    @MainActor
    @Test
    func anAllHiddenFirstPageGoesOnWithinTheCapThenShowsLoadMoreForThatPeriodOnly() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "hidden")])
        let allTime = SiteFilterFixture.gallery("All Time")
        let requested = LockIsolated<[Int]>([])
        var state = ToplistsReducer.State()
        state.rawLoadingState[.yesterday] = .loading
        state.rawGalleries[.allTime] = [allTime]
        let store = Self.makeStore(state, pages: Self.hiddenPages(1...6), requested: requested)

        await store.send(.fetchGalleriesDone(type: .yesterday, result: .success((
            pageNumber: PageNumber(current: 0, maximum: 10), galleries: [SiteFilterFixture.gallery("hidden 0")]
        ))))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(requested.value == [1, 2, 3, 4, 5])
        #expect(store.state.skip.isCapped)
        #expect(store.state.loadingState == .idle)
        #expect(store.state.filteredEmptyState == .moreAvailable)

        await store.send(.setToplistsType(.allTime))

        #expect(store.state.filteredEmptyState == nil)
        #expect(store.state.skip == SiteListSkip())
        #expect(store.state.displayedGalleries == [allTime])
        #expect(store.state.filteredEmptyState(for: .yesterday) == .moreAvailable)
    }

    @MainActor
    @Test
    func anAllHiddenJumpToPageResultCountsAsAFirstPage() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "hidden")])
        let visible = SiteFilterFixture.gallery("Visible")
        let requested = LockIsolated<[Int]>([])
        var state = ToplistsReducer.State()
        state.rawGalleries[.yesterday] = [SiteFilterFixture.gallery("Shown")]
        state.rawPageNumber[.yesterday] = PageNumber(current: 0, maximum: 10)
        state.rawLoadingState[.yesterday] = .idle
        let store = Self.makeStore(
            state, pages: [3: [SiteFilterFixture.gallery("hidden 3")], 4: [visible]], requested: requested
        )

        await store.send(.presentJumpPageAlert)
        await store.send(.binding(.set(\.jumpPageIndex, "4")))
        await store.send(.alert(.presented(.performJumpPage)))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(requested.value == [3, 4])
        #expect(store.state.visibleGalleries == [visible])
        #expect(store.state.loadingState == .idle)
        #expect(store.state.skip == SiteListSkip())
    }

    @MainActor
    @Test
    func laterHiddenPagesCapOnlyTheCurrentPeriodAndLoadMoreResetsIt() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "hidden")])
        let shown = SiteFilterFixture.gallery("Shown")
        let later = SiteFilterFixture.gallery("Later")
        var pages = Self.hiddenPages(1...6)
        pages[7] = [later]
        let requested = LockIsolated<[Int]>([])
        var state = ToplistsReducer.State()
        state.rawGalleries[.yesterday] = [shown]
        state.rawPageNumber[.yesterday] = PageNumber(current: 0, maximum: 10)
        state.rawLoadingState[.yesterday] = .idle
        state.rawSkip[.allTime] = Self.cappedSkip()
        let store = Self.makeStore(state, pages: pages, requested: requested)

        await store.send(.fetchMoreGalleries)
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(requested.value == [1, 2, 3, 4, 5, 6])
        #expect(store.state.skip.isCapped)
        #expect(store.state.footerLoadingState == .idle)
        #expect(store.state.filteredEmptyState == nil)
        #expect(store.state.visibleGalleries == [shown])

        await store.send(.fetchMoreGalleries)
        #expect(requested.value.count == 6)

        await store.send(.loadMoreTapped)
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(requested.value == [1, 2, 3, 4, 5, 6, 7])
        #expect(store.state.visibleGalleries == [shown, later])
        #expect(store.state.skip == SiteListSkip())
        #expect(store.state.rawSkip[.allTime]?.isCapped == true)
    }

    @MainActor
    @Test
    func aRuleChangeRefiltersEveryLoadedPeriodWithoutFetching() async throws {
        let first = SiteFilterFixture.gallery("First", uploader: "alpha")
        let second = SiteFilterFixture.gallery("Second", uploader: "beta")
        let requested = LockIsolated<[Int]>([])
        var state = ToplistsReducer.State()
        state.rawGalleries[.yesterday] = [first, second]
        state.rawGalleries[.pastYear] = [second]
        let store = Self.makeStore(state, requested: requested)

        try SiteFilterFixture.store([SiteFilterFixture.rule(.uploader, "beta")])
        #expect(store.state.visibleGalleries(for: .yesterday) == [first])
        #expect(store.state.visibleGalleries(for: .pastYear).isEmpty)
        #expect(store.state.filteredEmptyState(for: .pastYear) == .endOfList)

        SiteFilterFixture.store([])
        #expect(store.state.visibleGalleries(for: .pastYear) == [second])
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(requested.value.isEmpty)
    }
}
