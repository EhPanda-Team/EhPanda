import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import Foundation
import GalleryClient
@testable import HomeFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct HomeSkeletonAndHistoryRefreshTests {
    private static func makeGallery(gid: String, title: String) -> Gallery {
        Gallery(
            gid: gid,
            token: "tok\(gid)",
            title: title,
            rating: 4.5,
            tags: [],
            category: .doujinshi,
            pageCount: 24,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil
        )
    }

    @MainActor
    @Test
    func historyRefreshPreservesExistingGalleriesUntilFetchSucceeds() async {
        let existing = Self.makeGallery(gid: "101", title: "Existing")
        let updated = [
            Self.makeGallery(gid: "101", title: "Existing Updated"),
            Self.makeGallery(gid: "102", title: "Newer Entry")
        ]
        var state = HistoryReducer.State()
        state.$galleryHistory.withLock {
            $0 = [
                GalleryHistoryEntry(gid: "101", token: "tok101", lastOpenDate: Date(timeIntervalSince1970: 10)),
                GalleryHistoryEntry(gid: "102", token: "tok102", lastOpenDate: Date(timeIntervalSince1970: 20))
            ]
        }
        state.galleries = [existing]
        state.fetchedCount = 1

        let fetchMetadata: @Sendable (
            GalleryHost, [(gid: String, token: String)]
        ) async throws(AppError) -> [Gallery] = { _, _ in
            updated
        }

        let store = TestStore(initialState: state, reducer: HistoryReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.downloadClient = .noop
            $0.galleryClient.fetchGalleriesMetadata = fetchMetadata
        }

        await store.send(.fetchGalleries) {
            $0.loadingState = .loading
        }
        #expect(store.state.galleries == [existing])
        #expect(store.state.fetchedCount == 1)

        await store.receive(\.fetchGalleriesDone) {
            $0.loadingState = .idle
            $0.fetchedCount = 2
            $0.galleries = updated
        }
        await store.finish()
    }

    @MainActor
    @Test
    func clearingHistoryDropsGalleriesAndTransitionsToNotFound() async {
        let existing = Self.makeGallery(gid: "201", title: "Existing")
        var state = HistoryReducer.State()
        state.$galleryHistory.withLock {
            $0 = [GalleryHistoryEntry(gid: "201", token: "tok201", lastOpenDate: Date(timeIntervalSince1970: 10))]
        }
        state.galleries = [existing]
        state.fetchedCount = 1
        state.footerLoadingState = .failed(.networkingFailed)

        let store = TestStore(initialState: state, reducer: HistoryReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.downloadClient = .noop
        }

        await store.send(.clearHistoryGalleries) {
            $0.$galleryHistory.withLock({ $0.removeAll() })
            $0.galleries = []
            $0.fetchedCount = 0
            $0.footerLoadingState = .idle
            $0.loadingState = .failed(.notFound)
        }
        await store.finish()
    }

    @MainActor
    @Test
    func homeInitialSkeletonShowsOnlyWhileEmptyAndLoading() {
        #expect(HomePrimaryNavigationView.showsInitialSkeleton(
            popularLoadingState: .loading,
            popularIsEmpty: true,
            hasOtherSections: false
        ))
        #expect(!HomePrimaryNavigationView.showsInitialSkeleton(
            popularLoadingState: .loading,
            popularIsEmpty: false,
            hasOtherSections: false
        ))
        #expect(!HomePrimaryNavigationView.showsInitialSkeleton(
            popularLoadingState: .loading,
            popularIsEmpty: true,
            hasOtherSections: true
        ))
        #expect(!HomePrimaryNavigationView.showsInitialSkeleton(
            popularLoadingState: .idle,
            popularIsEmpty: true,
            hasOtherSections: false
        ))
        #expect(!HomePrimaryNavigationView.showsInitialSkeleton(
            popularLoadingState: .failed(.networkingFailed),
            popularIsEmpty: true,
            hasOtherSections: false
        ))
    }

    @Test
    func homeFrontPageColumnCountScalesDynamicallyWithContainerWidth() {
        let phonePortrait = HomeSkeletonMetrics.frontPageColumnCount(
            forWidth: 390, isMac: false, isVision: false, isRich: true
        )
        let phoneLandscape = HomeSkeletonMetrics.frontPageColumnCount(
            forWidth: 844, isMac: false, isVision: false, isRich: true
        )
        #expect(phonePortrait >= 2)
        #expect(phoneLandscape > phonePortrait)

        let padPortrait = HomeSkeletonMetrics.frontPageColumnCount(
            forWidth: 768, isMac: false, isVision: false, isRich: true
        )
        let padLandscape = HomeSkeletonMetrics.frontPageColumnCount(
            forWidth: 1366, isMac: false, isVision: false, isRich: true
        )
        #expect(padLandscape > padPortrait)

        let macNarrow = HomeSkeletonMetrics.frontPageColumnCount(
            forWidth: 700, isMac: true, isVision: false, isRich: true
        )
        let macWide = HomeSkeletonMetrics.frontPageColumnCount(
            forWidth: 1400, isMac: true, isVision: false, isRich: true
        )
        #expect(macWide > macNarrow)

        let visionNarrow = HomeSkeletonMetrics.frontPageColumnCount(
            forWidth: 960, isMac: false, isVision: true, isRich: true
        )
        let visionWide = HomeSkeletonMetrics.frontPageColumnCount(
            forWidth: 1400, isMac: false, isVision: true, isRich: true
        )
        #expect(visionWide > visionNarrow)

        #expect(!HomeSkeletonMetrics.usesTwoToplistColumns(
            viewportWidth: 390, rankingCoverWidth: 82, isMac: false
        ))
        #expect(!HomeSkeletonMetrics.usesTwoToplistColumns(
            viewportWidth: 1024, rankingCoverWidth: 82, isMac: false
        ))
        #expect(HomeSkeletonMetrics.usesTwoToplistColumns(
            viewportWidth: 1194, rankingCoverWidth: 82, isMac: false
        ))
        #expect(HomeSkeletonMetrics.usesTwoToplistColumns(
            viewportWidth: 900, rankingCoverWidth: 82, isMac: true
        ))
    }
}
