import AnalyticsClient
@testable import AppFeature
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import Foundation
@testable import GalleryFeature
import HapticsClient
import NetworkingFeature
import Testing
import TestingSupport

// `@MainActor` here is compiler-required, not stylistic: every case below builds a TCA
// `TestStore`, whose `init` and `state` accessor are main-actor-isolated. It is applied
// per member rather than to the suite so the type's `DownloadFeatureTestCase` conformance
// stays nonisolated — a main-actor conformance cannot be used from the `@Sendable`
// dependency closures these stores install.
@Suite(.isolatedAppStorage)
struct GalleryReducerMetadataTests: DownloadFeatureTestCase {
    /// The rating control counts half stars, so a 3.5-star rating must reopen as seven of them.
    @MainActor
    @Test
    func testGalleryReducerKeepsHalfStarUserRating() async throws {
        let gallery = sampleGallery()
        var detail = sampleGalleryDetail(gid: gallery.gid, title: gallery.title)
        detail.userRating = 3.5

        let store = makeMetadataTestStore(
            gid: gallery.gid, gallery: gallery,
            downloadValue: nil, updateCheckCount: LockedBox(0)
        )
        store.exhaustivity = .off

        await store.send(.fetchGalleryDetailDone(.success(GalleryDetailResponse(
            galleryDetail: detail, galleryState: GalleryState(gid: gallery.gid), apiKey: "", greeting: nil
        ))))
        await store.skipReceivedActions(strict: false)

        #expect(store.state.userRating == 7)
    }

    @MainActor
    @Test
    func testGalleryReducerDoesNotRequestVersionMetadataForUndownloadedGallery() async throws {
        let updateCheckCount = LockedBox(0)
        let gallery = sampleGallery()
        let detail = sampleGalleryDetail(gid: gallery.gid, title: gallery.title)
        let galleryState = GalleryState(gid: gallery.gid)

        let store = makeMetadataTestStore(
            gid: gallery.gid, gallery: gallery,
            downloadValue: nil, updateCheckCount: updateCheckCount
        )
        store.exhaustivity = .off

        await store.send(
            .fetchGalleryDetailDone(
                .success(GalleryDetailResponse(
                    galleryDetail: detail, galleryState: galleryState, apiKey: "", greeting: nil
                ))
            )
        )
        await store.skipReceivedActions(strict: false)

        #expect(updateCheckCount.value == 0)
        #expect(store.state.galleryVersionMetadata == nil)
        #expect(store.state.shouldCheckForRemoteUpdates == false)
        _ = galleryState
    }

    @MainActor
    @Test
    func testGalleryReducerRequestsVersionMetadataWhenBadgeArrivesAfterDetail() async throws {
        let updateCheckCount = LockedBox(0)
        let gallery = sampleGallery()
        let detail = sampleGalleryDetail(gid: gallery.gid, title: gallery.title)
        let galleryState = try sampleGalleryState(gid: gallery.gid)

        let completedDownload = sampleDownload(
            gid: gallery.gid, title: gallery.title, status: .completed
        )
        let store = makeDownloadedMetadataTestStore(
            gid: gallery.gid, gallery: gallery,
            downloadValue: nil, updateCheckCount: updateCheckCount
        )
        store.exhaustivity = .off

        await store.send(.fetchGalleryDetailDone(.success(GalleryDetailResponse(
            galleryDetail: detail, galleryState: galleryState, apiKey: "", greeting: nil
        ))))
        await store.skipReceivedActions(strict: false)
        #expect(updateCheckCount.value == 0)

        await store.send(.fetchDownloadBadgeDone(completedDownload))
        await drainGalleryMetadataEffects(
            store,
            condition: {
                updateCheckCount.value == 1 && store.state.galleryVersionMetadata != nil
            }
        )

        #expect(updateCheckCount.value == 1)
        #expect(store.state.shouldCheckForRemoteUpdates)
        #expect(store.state.didRequestVersionMetadata)
        #expect(store.state.galleryVersionMetadata != nil)
    }

    @MainActor
    @Test
    func testGalleryReducerRequestsVersionMetadataWhenBadgeArrivesBeforeDetail() async throws {
        let updateCheckCount = LockedBox(0)
        let gallery = sampleGallery()
        let detail = sampleGalleryDetail(gid: gallery.gid, title: gallery.title)
        let galleryState = try sampleGalleryState(gid: gallery.gid)

        let completedDownload = sampleDownload(
            gid: gallery.gid, title: gallery.title, status: .completed
        )
        let store = makeDownloadedMetadataTestStore(
            gid: gallery.gid, gallery: gallery,
            downloadValue: completedDownload, updateCheckCount: updateCheckCount
        )
        store.exhaustivity = .off

        await store.send(.fetchDownloadBadgeDone(completedDownload))
        await store.skipReceivedActions(strict: false)
        #expect(updateCheckCount.value == 0)

        await store.send(.fetchGalleryDetailDone(.success(GalleryDetailResponse(
            galleryDetail: detail, galleryState: galleryState, apiKey: "", greeting: nil
        ))))
        await drainGalleryMetadataEffects(
            store,
            condition: {
                updateCheckCount.value == 1 && store.state.galleryVersionMetadata != nil
            }
        )

        #expect(updateCheckCount.value == 1)
        #expect(store.state.shouldCheckForRemoteUpdates)
        #expect(store.state.didRequestVersionMetadata)
        #expect(store.state.galleryVersionMetadata != nil)
    }
}

// MARK: - Store Factory Helpers

private extension GalleryReducerMetadataTests {
    @MainActor
    func makeMetadataTestStore(
        gid: String, gallery: Gallery,
        downloadValue: DownloadedGallery?, updateCheckCount: LockedBox<Int>
    ) -> TestStoreOf<GalleryReducer> {
        var initialState = GalleryReducer.State(gallery: gallery)
        initialState.gid = gid
        return TestStore(
            initialState: initialState,
            reducer: GalleryReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.downloadClient = DownloadClient()
                $0.downloadClient.observeDownloads = {
                    AsyncStream { continuation in continuation.finish() }
                }
                $0.downloadClient.fetchDownloads = { [] }
                $0.downloadClient.fetchDownload = { _ in downloadValue }
                $0.downloadClient.refreshDownloads = {}
                $0.downloadClient.fetchVersionMetadata = { _, _ in
                    sampleVersionMetadata(gid: gallery.gid, token: gallery.token)
                }
                $0.downloadClient.updateRemoteVersion = { _, _ in
                    updateCheckCount.value += 1
                    return .none
                }
                $0.downloadClient.enqueue = { _ in }
                $0.downloadClient.togglePause = { _ in }
                $0.downloadClient.retry = { _, _ in }
                $0.downloadClient.delete = { _ in }
                $0.downloadClient.loadManifest = { _ in throw AppError.notFound }
                $0.downloadClient.loadLocalPageURLs = { _ in [:] }
                $0.hapticsClient = .noop
                $0.cookieClient = .noop
            }
        )
    }

    @MainActor
    func makeDownloadedMetadataTestStore(
        gid: String, gallery: Gallery,
        downloadValue: DownloadedGallery?, updateCheckCount: LockedBox<Int>
    ) -> TestStoreOf<GalleryReducer> {
        let updatedDownload = sampleDownload(
            gid: gallery.gid, title: gallery.title, status: .completed
        )
        var initialState = GalleryReducer.State(gallery: gallery)
        initialState.gid = gid
        return TestStore(
            initialState: initialState,
            reducer: GalleryReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.downloadClient = DownloadClient()
                $0.downloadClient.observeDownloads = {
                    AsyncStream { continuation in continuation.finish() }
                }
                $0.downloadClient.fetchDownloads = { [] }
                $0.downloadClient.fetchDownload = { _ in downloadValue }
                $0.downloadClient.refreshDownloads = {}
                $0.downloadClient.fetchVersionMetadata = { _, _ in
                    sampleVersionMetadata(gid: gallery.gid, token: gallery.token)
                }
                $0.downloadClient.updateRemoteVersion = { _, _ in
                    updateCheckCount.value += 1
                    return updatedDownload
                }
                $0.downloadClient.enqueue = { _ in }
                $0.downloadClient.togglePause = { _ in }
                $0.downloadClient.retry = { _, _ in }
                $0.downloadClient.delete = { _ in }
                $0.downloadClient.loadManifest = { _ in throw AppError.notFound }
                $0.downloadClient.loadLocalPageURLs = { _ in [:] }
                $0.hapticsClient = .noop
                $0.cookieClient = .noop
            }
        )
    }
}
