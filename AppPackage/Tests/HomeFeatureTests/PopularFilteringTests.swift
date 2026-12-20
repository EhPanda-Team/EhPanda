import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import Foundation
import GalleryClient
import HapticsClient
@testable import HomeFeature
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct PopularFilteringTests {
    @MainActor
    private static func makeStore(
        _ state: PopularReducer.State = PopularReducer.State(),
        cookieClient: CookieClient = .noop,
        fetchCount: LockIsolated<Int> = LockIsolated(0)
    ) -> TestStoreOf<PopularReducer> {
        var client = GalleryClient.unimplemented
        client.fetchPopularGalleries = { _, _ in
            fetchCount.withValue({ $0 += 1 })
            return []
        }
        let store = TestStore(initialState: state, reducer: PopularReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = cookieClient
            $0.hapticsClient = .noop
            $0.galleryClient = client
        }
        store.exhaustivity = .off
        return store
    }

    private static func storeGlobalFilter(_ filter: AppModels.Filter) {
        @Shared(.globalFilter) var globalFilter
        $globalFilter.withLock({ $0 = filter })
    }

    @MainActor
    @Test
    func theGlobalMinimumRatingHidesLowerRatedGalleriesOnlyWhenAdvancedIsOn() async {
        let low = SiteFilterFixture.gallery("Low", rating: 3.5)
        let high = SiteFilterFixture.gallery("High", rating: 4.5)
        Self.storeGlobalFilter(AppModels.Filter(advanced: true, minRatingActivated: true, minRating: 4))
        let store = Self.makeStore()

        await store.send(.fetchGalleriesDone(.success([low, high])))

        #expect(store.state.galleries == [low, high])
        #expect(store.state.visibleGalleries == [high])

        Self.storeGlobalFilter(AppModels.Filter(advanced: false, minRatingActivated: true, minRating: 4))
        #expect(store.state.visibleGalleries == [low, high])
    }

    @MainActor
    @Test(arguments: [("10", "20", ["Ten", "Twenty"]), ("20", "10", ["Nine", "Ten", "Twenty", "TwentyOne"])])
    func theGlobalPageRangeHidesGalleriesOutsideAValidRange(
        lower: String, upper: String, expected: [String]
    ) async {
        let galleries = [
            SiteFilterFixture.gallery("Nine", pageCount: 9),
            SiteFilterFixture.gallery("Ten", pageCount: 10),
            SiteFilterFixture.gallery("Twenty", pageCount: 20),
            SiteFilterFixture.gallery("TwentyOne", pageCount: 21)
        ]
        Self.storeGlobalFilter(
            AppModels.Filter(advanced: true, pageRangeActivated: true, pageLowerBound: lower, pageUpperBound: upper)
        )
        let store = Self.makeStore()

        await store.send(.fetchGalleriesDone(.success(galleries)))

        #expect(store.state.visibleGalleries.map(\.title) == expected)
    }

    @MainActor
    @Test
    func aTagRuleAndAHiddenMyTagHidePopularGalleriesWhenSignedIn() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.tag, "f:catgirl")])
        SiteFilterFixture.storeMyTags(hiding: ["artist:rom"])
        let ruled = SiteFilterFixture.gallery("Ruled", tags: [SiteFilterFixture.tag("female", "catgirl")])
        let hidden = SiteFilterFixture.gallery("Hidden", tags: [SiteFilterFixture.tag("artist", "rom")])
        let shown = SiteFilterFixture.gallery("Shown")
        let store = Self.makeStore(cookieClient: .testing(memberID: "1", passHash: "hash"))

        await store.send(.fetchGalleriesDone(.success([ruled, hidden, shown])))

        #expect(store.state.isSignedIn)
        #expect(store.state.visibleGalleries == [shown])
    }

    @MainActor
    @Test
    func aHiddenMyTagLeavesPopularAloneWhenSignedOut() async {
        SiteFilterFixture.storeMyTags(hiding: ["artist:rom"])
        let hidden = SiteFilterFixture.gallery("Hidden", tags: [SiteFilterFixture.tag("artist", "rom")])
        let store = Self.makeStore()

        await store.send(.fetchGalleriesDone(.success([hidden])))

        #expect(!store.state.isSignedIn)
        #expect(store.state.visibleGalleries == [hidden])
    }

    @MainActor
    @Test
    func anAllHiddenListShowsEndOfListAndASiteEmptyOneShowsNotFound() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.uploader, "hobohobo")])
        let store = Self.makeStore()

        await store.send(.fetchGalleriesDone(.success([SiteFilterFixture.gallery("One", uploader: "hobohobo")])))

        #expect(store.state.loadingState == .idle)
        #expect(store.state.visibleGalleries.isEmpty)
        #expect(store.state.filteredEmptyState == .endOfList)

        let emptyStore = Self.makeStore()
        await emptyStore.send(.fetchGalleriesDone(.success([])))

        #expect(emptyStore.state.loadingState == .failed(.notFound))
        #expect(emptyStore.state.filteredEmptyState == nil)
    }

    @MainActor
    @Test
    func aRuleOrGlobalFilterChangeRefiltersWithoutFetching() async throws {
        let low = SiteFilterFixture.gallery("Low", rating: 2.5)
        let other = SiteFilterFixture.gallery("Other", uploader: "someone")
        var state = PopularReducer.State()
        state.galleries = [low, other]
        let fetchCount = LockIsolated(0)
        let store = Self.makeStore(state, fetchCount: fetchCount)

        try SiteFilterFixture.store([SiteFilterFixture.rule(.uploader, "someone")])
        #expect(store.state.visibleGalleries == [low])

        Self.storeGlobalFilter(AppModels.Filter(advanced: true, minRatingActivated: true, minRating: 3))
        #expect(store.state.visibleGalleries.isEmpty)
        #expect(store.state.filteredEmptyState == .endOfList)

        SiteFilterFixture.store([])
        Self.storeGlobalFilter(AppModels.Filter())
        #expect(store.state.visibleGalleries == [low, other])
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(fetchCount.value == 0)
    }
}
