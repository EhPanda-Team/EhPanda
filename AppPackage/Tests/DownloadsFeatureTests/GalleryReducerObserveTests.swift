import AnalyticsClient
@testable import AppFeature
import AppLaunchAutomationClient
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import Foundation
import GalleryClient
@testable import GalleryFeature
import HapticsClient
import ReadingFeature
import Testing
import TestingSupport

// `@MainActor` here is compiler-required, not stylistic: every case below builds a TCA
// `TestStore`, whose `init` and `state` accessor are main-actor-isolated. It is applied
// per member rather than to the suite so the type's `DownloadFeatureTestCase` conformance
// stays nonisolated — a main-actor conformance cannot be used from the `@Sendable`
// dependency closures these stores install.
@Suite(.isolatedAppStorage)
struct GalleryReducerObserveTests: DownloadFeatureTestCase {
    @MainActor
    @Test
    func testGalleryReducerObservesDownloadBadgeTransitions() async {
        let gallery = sampleGallery()
        let detail = sampleGalleryDetail(gid: gallery.gid, title: gallery.title)
        let continuationBox = LockedBox<AsyncStream<[DownloadedGallery]>.Continuation?>(nil)
        let stream = AsyncStream<[DownloadedGallery]> { continuation in
            continuationBox.value = continuation
        }
        let store = makeObserveTestStore(gallery: gallery, detail: detail, stream: stream)
        store.dependencies.galleryClient.fetchGalleryDetail =
            GalleryClient.failing(.networkingFailed).fetchGalleryDetail
        store.exhaustivity = .off

        await store.send(.onPresented) {
            $0.hasLoadedDownloadBadge = false
            $0.didRunLaunchAutomation = false
        }
        await store.receive(\.fetchGalleryDetailDone)
        await store.skipReceivedActions(strict: false)

        continuationBox.value?.yield([
            sampleDownload(gid: gallery.gid, title: gallery.title, status: .queued)
        ])
        await store.receive(\.observeDownloadDone) {
            $0.downloadBadge = DownloadBadge(
                status: .queued,
                progress: .init(completedPageCount: 0, pageCount: 12)
            )
            $0.hasLoadedDownloadBadge = true
        }

        continuationBox.value?.yield([
            sampleDownload(
                gid: gallery.gid, title: gallery.title, status: .downloading,
                pageCount: 26, completedPageCount: 7
            )
        ])
        await store.receive(\.observeDownloadDone) {
            $0.downloadBadge = DownloadBadge(
                status: .active,
                progress: .init(completedPageCount: 7, pageCount: 26)
            )
            $0.hasLoadedDownloadBadge = true
        }

        continuationBox.value?.yield([
            sampleDownload(
                gid: gallery.gid, title: gallery.title, status: .completed,
                pageCount: 26, completedPageCount: 26
            )
        ])
        await store.receive(\.observeDownloadDone) {
            $0.downloadBadge = DownloadBadge(
                status: .completed,
                progress: .init(completedPageCount: 26, pageCount: 26)
            )
            $0.hasLoadedDownloadBadge = true
        }

        continuationBox.value?.finish()
        #expect(store.state.loadingState == .failed(.networkingFailed))
    }

    @MainActor
    @Test
    func testGalleryReducerOpenReadingUsesLocalManifestWhenAvailable() async throws {
        let download = sampleDownload(gid: "888", title: "Offline Archive", status: .completed, pageCount: 2)
        let manifest = try sampleManifest(gid: download.gid, title: download.title)
        var initialState = GalleryReducer.State(gallery: download.gallery, usesMacWindowRouting: false)
        initialState.galleryDetail = sampleGalleryDetail(gid: download.gid, title: download.title)

        let store = TestStore(
            initialState: initialState,
            reducer: GalleryReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                // The reader reads the launch's capture route on presentation.
                $0.appLaunchAutomationClient = .none
                // The reader's session tracking reads the date dependency on presentation (14-14).
                $0.date = .constant(Date(timeIntervalSince1970: 0))
                $0.downloadClient = makeLocalManifestClient(download: download, manifest: manifest)
                $0.hapticsClient = .noop
                $0.cookieClient = .noop
            }
        )
        store.exhaustivity = .off

        await store.send(.openReading)
        await store.skipReceivedActions(strict: false)

        #expect(store.state.destination?.reading?.contentSource == .local(download: download, manifest: manifest))
    }

    @MainActor
    @Test
    func testGalleryReducerOpenReadingFallsBackToRemoteWhenManifestUnavailable() async {
        let gallery = sampleGallery()
        let detail = sampleGalleryDetail(gid: gallery.gid, title: gallery.title)
        var initialState = GalleryReducer.State(gallery: gallery, usesMacWindowRouting: false)
        initialState.galleryDetail = detail

        let store = TestStore(
            initialState: initialState,
            reducer: GalleryReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                // The reader reads the launch's capture route on presentation.
                $0.appLaunchAutomationClient = .none
                // The reader's session tracking reads the date dependency on presentation (14-14).
                $0.date = .constant(Date(timeIntervalSince1970: 0))
                $0.downloadClient = makeNoManifestClient()
                $0.hapticsClient = .noop
                $0.cookieClient = .noop
            }
        )
        store.exhaustivity = .off

        await store.send(.openReading)
        await store.skipReceivedActions(strict: false)

        #expect(store.state.destination?.reading?.contentSource == .remote)
    }

}

// MARK: - Store Factory Helpers

private extension GalleryReducerObserveTests {
    @MainActor
    func makeObserveTestStore(
        gallery: Gallery, detail: GalleryDetail,
        stream: AsyncStream<[DownloadedGallery]>
    ) -> TestStoreOf<GalleryReducer> {
        var initialState = GalleryReducer.State(gallery: gallery, usesMacWindowRouting: false)
        initialState.galleryDetail = detail
        return TestStore(
            initialState: initialState,
            reducer: GalleryReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                // The reader's session tracking reads the date dependency on presentation (14-14).
                $0.date = .constant(Date(timeIntervalSince1970: 0))
                $0.downloadClient = DownloadClient()
                $0.downloadClient.observeDownloads = { stream }
                $0.downloadClient.fetchDownloads = { [] }
                $0.downloadClient.fetchDownload = { _ in nil }
                $0.downloadClient.refreshDownloads = {}
                $0.downloadClient.enqueue = { _ in }
                $0.downloadClient.togglePause = { _ in }
                $0.downloadClient.retry = { _, _ in }
                $0.downloadClient.delete = { _ in }
                $0.downloadClient.loadManifest = { _ in throw AppError.notFound }
                $0.downloadClient.loadLocalPageURLs = { _ in [:] }
                $0.downloadClient.fetchVersionMetadata = { _, _ in nil }
                $0.downloadClient.fetchFolders = { [] }
                $0.hapticsClient = .noop
                $0.cookieClient = .noop
                $0.date = .constant(.init(timeIntervalSince1970: 0))
            }
        )
    }

    func makeLocalManifestClient(
        download: DownloadedGallery, manifest: DownloadManifest
    ) -> DownloadClient {
        var client = DownloadClient()
        client.observeDownloads = {
            AsyncStream { continuation in continuation.finish() }
        }
        client.fetchDownloads = { [download] }
        client.fetchDownload = { gid in gid == download.gid ? download : nil }
        client.refreshDownloads = {}
        client.enqueue = { _ in }
        client.togglePause = { _ in }
        client.retry = { _, _ in }
        client.delete = { _ in }
        client.loadManifest = { gid in
            guard gid == download.gid else { throw AppError.notFound }
            return (download, manifest)
        }
        // A completed download has its pages on disk. Presenting the reader now runs its local-page
        // load in the same transition, and that load falls back to `.remote` when it finds nothing —
        // so a double that reports no files would contradict the completed download it hands out.
        client.loadLocalPageURLs = { gid in
            guard gid == download.gid else { return [:] }
            return manifest.pages.keys.reduce(into: [Int: URL]()) { urls, page in
                urls[page] = download.folderURL.appending(path: "\(page).jpg")
            }
        }
        return client
    }

    func makeNoManifestClient() -> DownloadClient {
        var client = DownloadClient()
        client.observeDownloads = {
            AsyncStream { continuation in continuation.finish() }
        }
        client.fetchDownloads = { [] }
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
