import AnalyticsClient
@testable import AppFeature
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import Foundation
@testable import GalleryFeature
import HapticsClient
import Testing
import TestingSupport

// `@MainActor` here is compiler-required, not stylistic: every case below builds a TCA
// `TestStore`, whose `init` and `state` accessor are main-actor-isolated. It is applied
// per member rather than to the suite so the type's `DownloadFeatureTestCase` conformance
// stays nonisolated — a main-actor conformance cannot be used from the `@Sendable`
// dependency closures these stores install.
@Suite(.isolatedAppStorage)
struct GalleryReducerMetadataUpdateTests: DownloadFeatureTestCase {
    @MainActor
    @Test
    func testGalleryReducerObserveDownloadDoneAlsoTriggersMetadataCheckWithoutDuplicateRequests() async throws {
        let updateCheckCount = LockedBox(0)
        let gallery = sampleGallery()
        let detail = sampleGalleryDetail(gid: gallery.gid, title: gallery.title)
        let completedDownload = sampleDownload(
            gid: gallery.gid, title: gallery.title, status: .completed
        )

        let store = makeUpdateTestStore(
            gid: gallery.gid, gallery: gallery, detail: detail,
            updatedDownload: completedDownload,
            updateCheckCount: updateCheckCount
        )
        store.exhaustivity = .off

        await store.send(.observeDownloadDone(completedDownload))
        await drainGalleryMetadataEffects(store, condition: { updateCheckCount.value == 1 })
        #expect(updateCheckCount.value == 1)

        await store.send(.observeDownloadDone(completedDownload))
        await store.skipReceivedActions(strict: false)
        #expect(updateCheckCount.value == 1)
    }

    @MainActor
    @Test
    func testGalleryReducerRemoteUpdateFlagDoesNotStayStickyWhenBadgeReturnsToNone() async throws {
        let updateCheckCount = LockedBox(0)
        let gallery = sampleGallery()
        let detail = sampleGalleryDetail(gid: gallery.gid, title: gallery.title)
        let completedDownload = sampleDownload(
            gid: gallery.gid, title: gallery.title, status: .completed
        )

        let store = makeUpdateTestStore(
            gid: gallery.gid, gallery: gallery, detail: detail,
            updatedDownload: completedDownload,
            updateCheckCount: updateCheckCount
        )
        store.exhaustivity = .off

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

        await store.send(.fetchDownloadBadgeDone(.none)) {
            $0.downloadBadge = .none
            $0.hasLoadedDownloadBadge = true
            $0.shouldCheckForRemoteUpdates = false
            $0.didRequestVersionMetadata = false
            $0.galleryVersionMetadata = nil
        }
        await store.skipReceivedActions(strict: false)

        #expect(store.state.shouldCheckForRemoteUpdates == false)
        #expect(store.state.didRequestVersionMetadata == false)
        #expect(store.state.galleryVersionMetadata == nil)
    }

    @MainActor
    @Test
    func testGalleryReducerDeleteDownloadResetsMetadataState() async {
        let download = sampleDownload(gid: "7733", title: "Reset Context", status: .completed)
        var initialState = GalleryReducer.State(gallery: download.gallery)
        initialState.galleryVersionMetadata = sampleVersionMetadata(
            gid: download.gid, token: download.token
        )
        initialState.didRequestVersionMetadata = true
        initialState.shouldCheckForRemoteUpdates = true

        let store = TestStore(
            initialState: initialState,
            reducer: GalleryReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.downloadClient = makeDeleteTestClient(download: download)
                $0.hapticsClient = .noop
                $0.cookieClient = .noop
            }
        )
        store.exhaustivity = .off

        await store.send(.deleteDownloadDone(.success(()))) {
            $0.galleryVersionMetadata = nil
            $0.didRequestVersionMetadata = false
            $0.shouldCheckForRemoteUpdates = false
        }
        await store.skipReceivedActions(strict: false)

        #expect(store.state.shouldCheckForRemoteUpdates == false)
        #expect(store.state.didRequestVersionMetadata == false)
        #expect(store.state.galleryVersionMetadata == nil)
    }

}

// MARK: - Store Factory Helpers

private extension GalleryReducerMetadataUpdateTests {
    @MainActor
    func makeUpdateTestStore(
        gid: String, gallery: Gallery, detail: GalleryDetail,
        updatedDownload: DownloadedGallery,
        updateCheckCount: LockedBox<Int>
    ) -> TestStoreOf<GalleryReducer> {
        var initialState = GalleryReducer.State(gallery: gallery)
        initialState.gid = gid
        initialState.galleryDetail = detail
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
                $0.downloadClient.fetchDownload = { _ in updatedDownload }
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

    func makeDeleteTestClient(download: DownloadedGallery) -> DownloadClient {
        var client = DownloadClient()
        client.observeDownloads = {
            AsyncStream { continuation in continuation.finish() }
        }
        client.fetchDownloads = { [download] }
        // After the delete the download no longer exists, so the follow-up badge re-fetch finds
        // nothing and `shouldCheckForRemoteUpdates` stays reset.
        client.fetchDownload = { _ in nil }
        client.refreshDownloads = {}
        client.enqueue = { _ in }
        client.togglePause = { _ in }
        client.retry = { _, _ in }
        client.delete = { _ in }
        client.loadManifest = { _ in throw AppError.notFound }
        client.loadLocalPageURLs = { _ in [:] }
        return client
    }
}
