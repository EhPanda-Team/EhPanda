import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import Foundation
@testable import HomeFeature
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct HomeFilteringTests {
    @MainActor
    private static func makeStore(
        _ state: HomeReducer.State = HomeReducer.State(),
        popular: [Gallery] = [],
        frontPage: [Gallery] = [],
        toplists: [Gallery] = [],
        cookieClient: CookieClient = .noop
    ) -> TestStoreOf<HomeReducer> {
        let store = TestStore(initialState: state, reducer: HomeReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = cookieClient
            $0.homeClient = HomeClient(
                fetchPopularGalleries: { (_: GalleryHost, _: AppModels.Filter) async throws(AppError) in popular },
                fetchFrontPageGalleries: { (_: GalleryHost, _: AppModels.Filter) async throws(AppError) in
                    (pageNumber: PageNumber(), galleries: frontPage)
                },
                fetchToplistsGalleries: { (_: GalleryHost, _: Int, _: Int?) async throws(AppError) in
                    (pageNumber: PageNumber(), galleries: toplists)
                }
            )
        }
        store.exhaustivity = .off
        return store
    }

    private static func storeGlobalFilter(_ filter: AppModels.Filter) {
        @Shared(.globalFilter) var globalFilter
        $globalFilter.withLock({ $0 = filter })
    }

    private static func loadedState(
        popular: [Gallery], frontPage: [Gallery], toplists: [Gallery]
    ) -> HomeReducer.State {
        var state = HomeReducer.State()
        state.popularGalleries = popular
        state.frontPageGalleries = frontPage
        for type in ToplistsType.allCases {
            state.toplistsGalleries[type.categoryIndex] = toplists
            state.toplistsLoadingState[type.categoryIndex] = .idle
        }
        return state
    }

    @MainActor
    @Test
    func withoutRulesTheCarouselIsTheFirstSixInTheirOrder() {
        let candidates = SiteFilterFixture.galleries("Popular", count: 8)
        var state = HomeReducer.State()
        state.popularGalleries = candidates

        #expect(state.visiblePopularGalleries == Array(candidates.prefix(6)))

        let capture = SiteFilterFixture.galleries("Capture", count: 6)
        state.popularGalleries = capture
        #expect(state.visiblePopularGalleries == capture)
    }

    @MainActor
    @Test
    func hiddenCarouselGalleriesAreReplacedByTheNextVisibleCandidates() throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "hidden")])
        let shown = SiteFilterFixture.galleries("Shown", count: 6)
        let firstHidden = [SiteFilterFixture.gallery("Hidden One")]
        let secondHidden = [SiteFilterFixture.gallery("Hidden Two")]
        var state = HomeReducer.State()
        state.popularGalleries = Array(shown.prefix(1)) + firstHidden + Array(shown.dropFirst().prefix(2))
            + secondHidden + Array(shown.dropFirst(3))

        #expect(state.popularGalleries.prefix(6).count(where: { $0.titleMatches("hidden") }) == 2)
        #expect(state.visiblePopularGalleries == shown)
    }

    @MainActor
    @Test
    func anAllHiddenPopularResponseLeavesHomeIdleWithoutACarousel() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.uploader, "hobohobo")])
        let store = Self.makeStore()

        await store.send(.fetchPopularGalleriesDone(.success([
            SiteFilterFixture.gallery("One", uploader: "hobohobo"),
            SiteFilterFixture.gallery("Two", uploader: "hobohobo")
        ])))

        #expect(store.state.popularLoadingState == .idle)
        #expect(!store.state.showsCarousel)
        #expect(store.state.currentCardID.isEmpty)

        await store.send(.fetchPopularGalleriesDone(.success([])))
        #expect(store.state.popularLoadingState == .failed(.notFound))
    }

    @MainActor
    @Test
    func hidingTheCurrentCardMovesToAValidCardOrClearsIt() async throws {
        let current = SiteFilterFixture.gallery("Card B")
        let next = SiteFilterFixture.gallery("Card C")
        var state = HomeReducer.State()
        state.popularGalleries = [SiteFilterFixture.gallery("Card A"), current, next]
            + SiteFilterFixture.galleries("Rest", count: 5)
        state.cardPageIndex = 1
        state.currentCardID = current.gid
        let store = Self.makeStore(state)

        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "Card B")])
        await store.send(.filtersChanged)

        #expect(store.state.cardPageIndex == 1)
        #expect(store.state.currentCardID == next.gid)

        try SiteFilterFixture.store([
            SiteFilterFixture.rule(.titleKeyword, "Card"), SiteFilterFixture.rule(.titleKeyword, "Rest")
        ])
        await store.send(.filtersChanged)

        #expect(store.state.currentCardID.isEmpty)
        #expect(store.state.visiblePopularGalleries.isEmpty)
    }

    @MainActor
    @Test
    func theWallFiltersBeforeRemovingRepeatedTitles() throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.uploader, "blocked")])
        let hidden = SiteFilterFixture.gallery("A", uploader: "blocked")
        let visible = SiteFilterFixture.gallery("A ")
        let other = SiteFilterFixture.gallery("B")
        var state = HomeReducer.State()
        state.frontPageGalleries = [hidden, visible, other]

        #expect(state.visibleFrontPageGalleries == [visible, other])
        #expect(state.showsCoverWall)
    }

    @MainActor
    @Test
    func withoutRulesTheWallIsTheFirstTwentyFiveWithRepeatsRemoved() {
        var galleries = SiteFilterFixture.galleries("Front", count: 30)
        galleries.insert(SiteFilterFixture.gallery("Front 0 "), at: 3)
        var state = HomeReducer.State()
        state.frontPageGalleries = galleries

        #expect(state.visibleFrontPageGalleries == galleries.prefix(25).filter({ $0.title != "Front 0 " }))
        #expect(state.visibleFrontPageGalleries.count == 24)
    }

    @MainActor
    @Test
    func sectionsHideWhenTooFewGalleriesAreVisible() throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "hidden")])
        var state = HomeReducer.State()
        state.frontPageGalleries = [SiteFilterFixture.gallery("Shown"), SiteFilterFixture.gallery("hidden 1")]
        let yesterday = ToplistsType.yesterday.categoryIndex
        let allTime = ToplistsType.allTime.categoryIndex
        state.toplistsGalleries[yesterday] = [SiteFilterFixture.gallery("hidden 2")]
        state.toplistsGalleries[allTime] = [SiteFilterFixture.gallery("Ranked")]

        #expect(!state.showsCoverWall)
        #expect(!state.showsToplistsColumn(index: yesterday))
        #expect(state.showsToplistsColumn(index: allTime))
        #expect(state.showsToplists)

        for type in ToplistsType.allCases {
            state.toplistsGalleries[type.categoryIndex] = [SiteFilterFixture.gallery("hidden \(type.rawValue)")]
        }
        #expect(!state.showsToplists)
    }

    @MainActor
    @Test
    func homeIsFilteredEmptyOnlyWhenEverySectionLoadedAndNothingIsVisible() throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "hidden")])
        var state = Self.loadedState(
            popular: [SiteFilterFixture.gallery("hidden popular")],
            frontPage: SiteFilterFixture.galleries("hidden front", count: 3),
            toplists: [SiteFilterFixture.gallery("hidden top")]
        )
        #expect(state.isFilteredEmpty)

        state.frontPageLoadingState = .loading
        #expect(!state.isFilteredEmpty)
        state.frontPageLoadingState = .idle

        state.toplistsLoadingState[ToplistsType.pastYear.categoryIndex] = .failed(.notFound)
        #expect(!state.isFilteredEmpty)
        state.toplistsLoadingState[ToplistsType.pastYear.categoryIndex] = .idle

        let popular = state.popularGalleries
        state.popularGalleries = []
        #expect(!state.isFilteredEmpty)
        state.popularGalleries = popular
        #expect(state.isFilteredEmpty)

        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "front")])
        #expect(!state.isFilteredEmpty)
        #expect(state.showsCarousel)
    }

    @MainActor
    @Test
    func thePopularMinimumRatingHidesCarouselGalleriesOnly() {
        Self.storeGlobalFilter(AppModels.Filter(advanced: true, minRatingActivated: true, minRating: 4))
        let low = SiteFilterFixture.gallery("Low", rating: 3)
        let high = SiteFilterFixture.gallery("High", rating: 4.5)
        let state = Self.loadedState(popular: [low, high], frontPage: [low, high], toplists: [low])

        #expect(state.visiblePopularGalleries == [high])
        #expect(state.visibleFrontPageGalleries == [low, high])
        #expect(state.visibleToplistsGalleries(index: ToplistsType.yesterday.categoryIndex) == [low])
    }

    @MainActor
    @Test
    func theFilterValueChangesWithTheFiltersButNotWithLoading() async throws {
        let store = Self.makeStore(
            popular: SiteFilterFixture.galleries("Popular", count: 3),
            frontPage: SiteFilterFixture.galleries("Front", count: 3),
            toplists: SiteFilterFixture.galleries("Top", count: 3),
            cookieClient: .testing(memberID: "fixture", passHash: "fixture")
        )
        let initial = store.state.homeFilterValue

        await store.send(.fetchAllGalleries)
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(store.state.isSignedIn)
        #expect(store.state.homeFilterValue == initial)

        try SiteFilterFixture.store([SiteFilterFixture.rule(.uploader, "someone")])
        let afterRules = store.state.homeFilterValue
        #expect(afterRules != initial)

        SiteFilterFixture.storeMyTags(hiding: ["artist:rom"])
        let afterMyTags = store.state.homeFilterValue
        #expect(afterMyTags != afterRules)

        Self.storeGlobalFilter(AppModels.Filter(advanced: true, minRatingActivated: true, minRating: 3))
        #expect(store.state.homeFilterValue != afterMyTags)
    }
}
