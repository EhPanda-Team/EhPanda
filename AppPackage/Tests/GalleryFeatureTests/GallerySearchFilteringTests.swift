import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import Foundation
import GalleryClient
@testable import GalleryFeature
import HapticsClient
import NetworkingFeature
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct GallerySearchFilteringTests {
    private static func tag(_ namespace: String, _ text: String) -> GalleryTag {
        GalleryTag(
            rawNamespace: namespace,
            contents: [.init(rawNamespace: namespace, text: text, isVotedUp: false, isVotedDown: false)]
        )
    }

    private static func gallery(
        _ title: String, tags: [GalleryTag] = [], metadataTags: [GalleryTag]? = nil
    ) -> Gallery {
        Gallery(
            gid: UUID().uuidString, token: "", title: title, rating: 4, tags: tags, metadataTags: metadataTags,
            category: .doujinshi, uploader: "uploader", pageCount: 20, postedDate: .distantPast,
            coverURL: nil, galleryURL: nil
        )
    }

    private static func storeRules(_ rules: [SiteFilterRule]) {
        @Shared(.siteFilterRules) var siteFilterRules
        $siteFilterRules.withLock({ $0 = SiteFilterRules(rules: rules) })
    }

    @MainActor
    private static func makeStore(
        _ state: GallerySearchReducer.State = GallerySearchReducer.State(keyword: "female:catgirl"),
        pages: [String: [Gallery]] = [:],
        next: [String: String] = [:],
        requested: LockIsolated<[String]> = LockIsolated([])
    ) -> TestStoreOf<GallerySearchReducer> {
        var client = GalleryClient.unimplemented
        client.fetchMoreSearchGalleries = { _, _, _, cursor throws(AppError) in
            requested.withValue({ $0.append(cursor) })
            guard let galleries = pages[cursor] else { throw AppError.notFound }
            return GalleriesResult(pageNumber: PageNumber(nextCursor: next[cursor]), galleries: galleries)
        }
        let store = TestStore(initialState: state, reducer: GallerySearchReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.hapticsClient = .noop
            $0.galleryClient = client
        }
        store.exhaustivity = .off
        return store
    }

    @MainActor
    @Test
    func aTagSearchForABlockedTagShowsTheFilteredEmptyView() async throws {
        let rule = try #require(SiteFilterRule(kind: .tag, value: "female:catgirl"))
        Self.storeRules([rule])
        let store = Self.makeStore()

        await store.send(.fetchGalleriesDone(.success((
            pageNumber: PageNumber(), galleries: [Self.gallery("One", tags: [Self.tag("female", "catgirl")])]
        ))))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(store.state.visibleGalleries.isEmpty)
        #expect(store.state.loadingState == .idle)
        #expect(store.state.filteredEmptyState == .endOfList)
    }

    @MainActor
    @Test
    func aNamespaceRuleHidesGalleriesByListOrMetadataTags() async throws {
        let rule = try #require(SiteFilterRule(kind: .namespace, value: "parody"))
        Self.storeRules([rule])
        let listed = Self.gallery("Listed", tags: [Self.tag("parody", "series")])
        let metadata = Self.gallery("Metadata", metadataTags: [Self.tag("parody", "other series")])
        let plain = Self.gallery("Plain", tags: [Self.tag("female", "glasses")])
        let store = Self.makeStore()

        await store.send(.fetchGalleriesDone(.success((
            pageNumber: PageNumber(), galleries: [listed, metadata, plain]
        ))))
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(store.state.visibleGalleries == [plain])
    }

    @MainActor
    @Test
    func hiddenLaterPagesStopAtTheCapAndShowTheFooter() async throws {
        let rule = try #require(SiteFilterRule(kind: .titleKeyword, value: "hidden"))
        Self.storeRules([rule])
        let shown = Self.gallery("Shown")
        var pages = [String: [Gallery]]()
        var next = [String: String]()
        for index in 1...6 {
            pages[String(index)] = [Self.gallery("hidden \(index)")]
            next[String(index)] = String(index + 1)
        }
        let requested = LockIsolated<[String]>([])
        var state = GallerySearchReducer.State(keyword: "anything")
        state.galleries = [shown]
        state.pageNumber = PageNumber(nextCursor: "1")
        let store = Self.makeStore(state, pages: pages, next: next, requested: requested)

        await store.send(.fetchMoreGalleries)
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(requested.value == ["1", "2", "3", "4", "5", "6"])
        #expect(store.state.skip.isCapped)
        #expect(store.state.footerLoadingState == .idle)
        #expect(store.state.visibleGalleries == [shown])

        await store.send(.fetchMoreGalleries)
        #expect(requested.value.count == 6)
    }

    @MainActor
    @Test
    func aRuleChangeRefiltersDetailSearchWithoutFetching() async throws {
        let first = Self.gallery("First", tags: [Self.tag("female", "catgirl")])
        let second = Self.gallery("Second")
        let requested = LockIsolated<[String]>([])
        var state = GallerySearchReducer.State(keyword: "anything")
        state.galleries = [first, second]
        let store = Self.makeStore(state, requested: requested)

        let rule = try #require(SiteFilterRule(kind: .tag, value: "f:catgirl"))
        Self.storeRules([rule])
        #expect(store.state.visibleGalleries == [second])

        Self.storeRules([])
        #expect(store.state.visibleGalleries == [first, second])
        await store.finish()
        await store.skipReceivedActions(strict: false)
        #expect(requested.value.isEmpty)
    }
}
