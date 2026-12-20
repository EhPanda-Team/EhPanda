import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import Foundation
import GalleryClient
import HapticsClient
@testable import HomeFeature
import NetworkingFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct FrontPageFilteringTests {
    @MainActor
    private static func makeStore(
        _ state: FrontPageReducer.State = FrontPageReducer.State(),
        pages: [String: GalleriesResult] = [:],
        requested: LockIsolated<[String]> = LockIsolated([]),
        cookieClient: CookieClient = .noop
    ) -> TestStoreOf<FrontPageReducer> {
        let store = TestStore(initialState: state, reducer: FrontPageReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = cookieClient
            $0.hapticsClient = .noop
            $0.galleryClient = .cursorPages(pages, recordingInto: requested)
        }
        store.exhaustivity = .off
        return store
    }

    @MainActor
    @Test
    func aTitleKeywordRuleHidesAFrontPageGalleryButKeepsItInTheRawList() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "hidden")])
        let first = SiteFilterFixture.gallery("A")
        let hidden = SiteFilterFixture.gallery("hidden B")
        let last = SiteFilterFixture.gallery("C")
        let store = Self.makeStore()

        await store.send(.fetchGalleriesDone(.success(SiteFilterFixture.page([first, hidden, last], next: "2"))))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(store.state.galleries == [first, hidden, last])
        #expect(store.state.visibleGalleries == [first, last])
        #expect(store.state.displayedGalleries == [first, last])
        #expect(store.state.loadingState == .idle)
        #expect(store.state.filteredEmptyState == nil)
    }

    @MainActor
    @Test
    func anAllHiddenFirstPageGoesOnBehindTheLoadingViewUntilAGalleryIsVisible() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "hidden")])
        let visible = SiteFilterFixture.gallery("Visible")
        let requested = LockIsolated<[String]>([])
        var state = FrontPageReducer.State()
        state.loadingState = .loading
        let store = Self.makeStore(
            state, pages: ["2": SiteFilterFixture.page([visible], next: "3")], requested: requested
        )

        await store.send(.fetchGalleriesDone(.success(SiteFilterFixture.page(
            [SiteFilterFixture.gallery("hidden 1")], next: "2"
        )))) {
            $0.loadingState = .loading
        }
        await store.receive(\.fetchMoreGalleries)
        await store.receive(\.fetchMoreGalleriesDone)
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(requested.value == ["2"])
        #expect(store.state.loadingState == .idle)
        #expect(store.state.visibleGalleries == [visible])
        #expect(store.state.skip == SiteListSkip())
    }

    @MainActor
    @Test
    func sixHiddenPagesStopAfterTheFifthContinuationAndLoadMoreGoesOn() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "hidden")])
        let visible = SiteFilterFixture.gallery("Visible")
        let requested = LockIsolated<[String]>([])
        var pages = SiteFilterFixture.hiddenChain(
            from: 1, through: 5, then: SiteFilterFixture.page([SiteFilterFixture.gallery("hidden 5")], next: "6")
        )
        pages["6"] = SiteFilterFixture.page([visible], next: nil)
        var state = FrontPageReducer.State()
        state.loadingState = .loading
        let store = Self.makeStore(state, pages: pages, requested: requested)

        await store.send(.fetchGalleriesDone(.success(SiteFilterFixture.page(
            [SiteFilterFixture.gallery("hidden 0")], next: "1"
        ))))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(requested.value == ["1", "2", "3", "4", "5"])
        #expect(store.state.loadingState == .idle)
        #expect(store.state.skip.isCapped)
        #expect(store.state.filteredEmptyState == .moreAvailable)

        await store.send(.fetchMoreGalleries)
        #expect(requested.value == ["1", "2", "3", "4", "5"])

        await store.send(.loadMoreTapped) {
            $0.loadingState = .loading
        }
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(requested.value == ["1", "2", "3", "4", "5", "6"])
        #expect(store.state.skip == SiteListSkip())
        #expect(store.state.visibleGalleries == [visible])
        #expect(store.state.filteredEmptyState == nil)
    }

    @MainActor
    @Test
    func anAllHiddenLastFirstPageEndsTheListAndASiteEmptyPageKeepsNotFound() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "hidden")])
        let store = Self.makeStore()

        await store.send(.fetchGalleriesDone(.success(SiteFilterFixture.page(
            [SiteFilterFixture.gallery("hidden 1")], next: nil
        ))))
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(store.state.loadingState == .idle)
        #expect(store.state.filteredEmptyState == .endOfList)

        await store.send(.fetchGalleriesDone(.success(SiteFilterFixture.page([], next: nil))))
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(store.state.loadingState == .failed(.notFound))
        #expect(store.state.filteredEmptyState == nil)
    }

    @MainActor
    @Test
    func theKeywordFiltersOnlyVisibleGalleriesAndNeverGoesOn() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.uploader, "blocked")])
        let match = SiteFilterFixture.gallery("Match One")
        let blockedMatch = SiteFilterFixture.gallery("Match Two", uploader: "blocked")
        let other = SiteFilterFixture.gallery("Other")
        let requested = LockIsolated<[String]>([])
        var state = FrontPageReducer.State()
        state.keyword = "match"
        let store = Self.makeStore(state, requested: requested)

        await store.send(.fetchGalleriesDone(.success(SiteFilterFixture.page([match, blockedMatch, other], next: "2"))))
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(store.state.displayedGalleries == [match])

        await store.send(.binding(.set(\.keyword, "nothing")))
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(store.state.displayedGalleries.isEmpty)
        #expect(store.state.filteredEmptyState == nil)
        #expect(requested.value.isEmpty)
    }

    @MainActor
    @Test
    func anAllHiddenDateSeekResultCountsAsAFirstPageAndASiteEmptyOneKeepsNotFound() async throws {
        try SiteFilterFixture.store([SiteFilterFixture.rule(.titleKeyword, "hidden")])
        let requested = LockIsolated<[String]>([])
        let pages = SiteFilterFixture.hiddenChain(
            from: 1, through: 5, then: SiteFilterFixture.page([SiteFilterFixture.gallery("hidden 5")], next: "6")
        )
        var state = FrontPageReducer.State()
        state.loadingState = .loading
        let store = Self.makeStore(state, pages: pages, requested: requested)

        await store.send(.performDateSeekDone(.success(SiteFilterFixture.page(
            [SiteFilterFixture.gallery("hidden 0")], next: "1"
        ))))
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(requested.value == ["1", "2", "3", "4", "5"])
        #expect(store.state.filteredEmptyState == .moreAvailable)

        await store.send(.performDateSeekDone(.success(SiteFilterFixture.page([], next: nil))))
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(store.state.loadingState == .failed(.notFound))
    }

    @MainActor
    @Test
    func myTagsHiddenAppliesSignedInOnly() async throws {
        SiteFilterFixture.storeMyTags(hiding: ["female:catgirl"])
        let tagged = SiteFilterFixture.gallery(
            "Tagged", metadataTags: [SiteFilterFixture.tag("female", "catgirl")]
        )
        let plain = SiteFilterFixture.gallery("Plain")
        let signedIn = Self.makeStore(cookieClient: .testing(memberID: "fixture", passHash: "fixture"))

        await signedIn.send(.fetchGalleriesDone(.success(SiteFilterFixture.page([tagged, plain], next: nil))))
        await signedIn.finish()
        #expect(signedIn.state.visibleGalleries == [plain])

        let signedOut = Self.makeStore()
        await signedOut.send(.fetchGalleriesDone(.success(SiteFilterFixture.page([tagged, plain], next: nil))))
        await signedOut.finish()
        #expect(signedOut.state.visibleGalleries == [tagged, plain])

        try SiteFilterFixture.store([SiteFilterFixture.rule(.tag, "female:catgirl")])
        #expect(signedOut.state.visibleGalleries == [plain])
    }

    @MainActor
    @Test
    func aLiveRuleChangeRefiltersWithoutFetching() async throws {
        let first = SiteFilterFixture.gallery("First", uploader: "alpha")
        let second = SiteFilterFixture.gallery("Second", uploader: "beta")
        let requested = LockIsolated<[String]>([])
        var state = FrontPageReducer.State()
        state.galleries = [first, second]
        state.pageNumber = PageNumber(nextCursor: "2")
        let store = Self.makeStore(state, requested: requested)

        try SiteFilterFixture.store([SiteFilterFixture.rule(.uploader, "alpha")])
        #expect(store.state.visibleGalleries == [second])

        try SiteFilterFixture.store([SiteFilterFixture.rule(.namespace, "artist")])
        #expect(store.state.visibleGalleries == [first, second])

        try SiteFilterFixture.store([
            SiteFilterFixture.rule(.uploader, "alpha"), SiteFilterFixture.rule(.uploader, "beta")
        ])
        #expect(store.state.visibleGalleries.isEmpty)
        #expect(store.state.filteredEmptyState == .moreAvailable)

        var lastPage = FrontPageReducer.State()
        lastPage.galleries = [first, second]
        #expect(lastPage.filteredEmptyState == .endOfList)

        SiteFilterFixture.store([])
        #expect(store.state.visibleGalleries == [first, second])
        #expect(store.state.filteredEmptyState == nil)
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(requested.value.isEmpty)
    }
}
