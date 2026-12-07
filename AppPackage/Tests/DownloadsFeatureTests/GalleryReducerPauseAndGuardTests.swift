import AnalyticsClient
@testable import AppFeature
import AppLaunchAutomationClient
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
struct GalleryReducerPauseAndGuardTests: DownloadFeatureTestCase {
    @MainActor
    @Test
    func testGalleryReducerLaunchAutomationDoesNotRedownloadWhenBadgeIsResolved() async {
        let gallery = sampleGallery()
        let detail = sampleGalleryDetail(gid: gallery.gid, title: gallery.title)
        let completedDownload = sampleDownload(
            gid: gallery.gid, title: gallery.title, status: .completed
        )
        var initialState = GalleryReducer.State(gallery: gallery)
        initialState.galleryDetail = detail

        let store = TestStore(
            initialState: initialState,
            reducer: GalleryReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.appLaunchAutomationClient = appLaunchAutomationClient(
                    autoDownloadGID: gallery.gid
                )
                $0.downloadClient = .noop
                $0.hapticsClient = .noop
                $0.cookieClient = .noop
            }
        )
        store.exhaustivity = .off

        await store.send(.fetchDownloadBadgeDone(completedDownload)) {
            $0.downloadBadge = completedDownload.badge
            $0.hasLoadedDownloadBadge = true
        }
        await store.send(.runLaunchAutomationIfNeeded) {
            $0.didRunLaunchAutomation = true
        }
    }

    @MainActor
    @Test
    func testGalleryReducerIgnoresStartDownloadWhilePreparing() async {
        let gallery = sampleGallery()
        let detail = sampleGalleryDetail(gid: gallery.gid, title: gallery.title)
        let enqueueCount = LockedBox(0)

        var initialState = GalleryReducer.State(gallery: gallery)
        initialState.galleryDetail = detail
        initialState.isPreparingDownload = true

        let store = TestStore(
            initialState: initialState,
            reducer: GalleryReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.downloadClient = DownloadClient()
                $0.downloadClient.observeDownloads = {
                    AsyncStream { continuation in
                        continuation.finish()
                    }
                }
                $0.downloadClient.fetchDownloads = { [] }
                $0.downloadClient.fetchDownload = { _ in nil }
                $0.downloadClient.refreshDownloads = {}
                $0.downloadClient.enqueue = { _ in
                    enqueueCount.value += 1
                }
                $0.downloadClient.togglePause = { _ in }
                $0.downloadClient.retry = { _, _ in }
                $0.downloadClient.delete = { _ in }
                $0.downloadClient.loadManifest = { _ in throw AppError.notFound }
                $0.hapticsClient = .noop
                $0.cookieClient = .noop
            }
        )

        await store.send(.startDownload("Folder"))

        #expect(enqueueCount.value == 0)
        #expect(store.state.isPreparingDownload)
        #expect(store.state.downloadBadge == .none)
    }

    @MainActor
    @Test
    func testGalleryReducerTogglesPauseForActiveDownload() async {
        let gallery = sampleGallery()
        let detail = sampleGalleryDetail(gid: gallery.gid, title: gallery.title)
        let pausedDownload = sampleDownload(
            gid: gallery.gid, title: gallery.title, status: .paused,
            pageCount: 26, completedPageCount: 7
        )
        let togglePauseCount = LockedBox(0)

        var initialState = GalleryReducer.State(gallery: gallery)
        initialState.galleryDetail = detail
        initialState.downloadBadge = DownloadBadge(
            status: .active,
            progress: .init(completedPageCount: 7, pageCount: 26)
        )

        let store = makeTogglePauseStore(
            initialState: initialState,
            pausedDownload: pausedDownload,
            togglePauseCount: togglePauseCount
        )

        await store.send(.toggleDownloadPause) { $0.isPreparingDownload = true }
        await store.receive(\.toggleDownloadPauseDone) {
            $0.isPreparingDownload = false
            $0.downloadBadge = DownloadBadge(
                status: .inactive,
                progress: .init(completedPageCount: 7, pageCount: 26)
            )
            $0.hasLoadedDownloadBadge = true
        }
        await store.receive(\.fetchDownloadBadge)
        await store.receive(\.fetchDownloadBadgeDone, pausedDownload) {
            $0.downloadBadge = pausedDownload.badge
            $0.hasLoadedDownloadBadge = true
        }

        #expect(togglePauseCount.value == 1)
        #expect(store.state.downloadBadge == pausedDownload.badge)
        #expect(store.state.isPreparingDownload == false)
    }

}

// MARK: - Store Factory Helpers

private extension GalleryReducerPauseAndGuardTests {
    @MainActor
    func makeTogglePauseStore(
        initialState: GalleryReducer.State,
        pausedDownload: DownloadedGallery,
        togglePauseCount: LockedBox<Int>
    ) -> TestStoreOf<GalleryReducer> {
        let store = TestStore(
            initialState: initialState,
            reducer: GalleryReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.downloadClient = DownloadClient()
                $0.downloadClient.observeDownloads = { AsyncStream { continuation in continuation.finish() } }
                $0.downloadClient.fetchDownloads = { [] }
                $0.downloadClient.fetchDownload = { _ in pausedDownload }
                $0.downloadClient.refreshDownloads = {}
                $0.downloadClient.enqueue = { _ in }
                $0.downloadClient.togglePause = { _ in
                    togglePauseCount.value += 1
                }
                $0.downloadClient.retry = { _, _ in }
                $0.downloadClient.delete = { _ in }
                $0.downloadClient.loadManifest = { _ in throw AppError.notFound }
                $0.downloadClient.loadLocalPageURLs = { _ in [:] }
                $0.downloadClient.fetchVersionMetadata = { _, _ in nil }
                $0.hapticsClient = .noop
                $0.cookieClient = .noop
            }
        )
        store.exhaustivity = .off
        return store
    }
}
