import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import Foundation
@testable import HomeFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct ToplistsSectionSliceTests {
    private static func galleries(_ count: Int) -> [Gallery] {
        (0..<count).map({ SiteFilterFixture.gallery("Gallery \($0)") })
    }

    @MainActor
    @Test(arguments: [(5, 3), (3, 3), (2, 2), (1, 1), (0, 0)])
    func theCompactSliceKeepsUpToThreeVisibleGalleries(count: Int, expected: Int) {
        let visible = Self.galleries(count)
        let slice = ToplistsSection.compactSlice(visible)
        #expect(slice == Array(visible.prefix(expected)))
    }

    @MainActor
    @Test
    func aPeriodThatNeverLoadedShowsSkeletonWhileLoading() {
        #expect(ToplistsSection.columnGalleries(index: 15, in: [:]) == nil)
        #expect(ToplistsSection.showsColumnSkeleton(index: 15, in: [:], isLoading: true))
        #expect(!ToplistsSection.showsColumnSkeleton(index: 15, in: [:], isLoading: false))
    }

    @MainActor
    @Test
    func aLoadedPeriodWithNoVisibleGalleryHidesItsColumn() {
        let visible = Self.galleries(2)
        let galleries: [Int: [Gallery]] = [15: [], 13: visible]
        #expect(ToplistsSection.columnGalleries(index: 15, in: galleries) == nil)
        #expect(!ToplistsSection.showsColumnSkeleton(index: 15, in: galleries, isLoading: true))
        #expect(ToplistsSection.columnGalleries(index: 13, in: galleries) == visible)
        #expect(ToplistsSection.columnGalleries(index: 12, in: galleries) == nil)
        #expect(ToplistsSection.showsColumnSkeleton(index: 12, in: galleries, isLoading: true))
    }

    @MainActor
    @Test
    func periodsThatFailedToLoadLeaveHomeWithoutPlaceholders() async {
        let store = TestStore(initialState: HomeReducer.State(), reducer: HomeReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.homeClient.fetchToplistsGalleries = { (_: GalleryHost, _: Int, _: Int?) async throws(AppError) in
                throw .notFound
            }
        }
        store.exhaustivity = .off

        await store.send(.fetchAllToplistsGalleries)
        await store.skipReceivedActions()

        for type in ToplistsType.allCases {
            #expect(store.state.toplistsLoadingState[type.categoryIndex] == .failed(.notFound))
        }
        #expect(!store.state.showsToplists)
        #expect(!store.state.isToplistsFilteredEmpty)
    }

    @MainActor
    @Test
    func aFailedPeriodHasNoColumnUnlessAnEarlierLoadFilledIt() {
        let loaded = Self.galleries(2)
        var state = HomeReducer.State()
        state.toplistsLoadingState = [15: .failed(.notFound), 13: .failed(.networkingFailed), 12: .loading]
        state.toplistsGalleries[13] = loaded
        let columns = state.toplistsColumnGalleries

        #expect(ToplistsSection.columnGalleries(index: 15, in: columns) == nil)
        #expect(!ToplistsSection.showsColumnSkeleton(index: 15, in: columns, isLoading: true))
        #expect(ToplistsSection.columnGalleries(index: 13, in: columns) == loaded)
        #expect(!ToplistsSection.showsColumnSkeleton(index: 13, in: columns, isLoading: true))
        #expect(ToplistsSection.columnGalleries(index: 12, in: columns) == nil)
        #expect(ToplistsSection.showsColumnSkeleton(index: 12, in: columns, isLoading: true))
        #expect(state.showsToplists)
    }

    #if os(macOS)
    @MainActor
    @Test
    func macTwoColumnMinimumTextWidthFitsHalfWidthRowsInStandardWindow() {
        #expect(ToplistsSection.minimumTextColumnWidth == 200)
    }
    #endif
}
