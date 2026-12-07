import AnalyticsClient
@testable import AppFeature
import AppModels
import AppTools
import ClipboardClient
import ComposableArchitecture
import CookieClient
import DownloadClient
import Foundation
@testable import GalleryFeature
import HapticsClient
import ImageClient
@testable import ReadingFeature
import Testing
import TestingSupport

// `@MainActor` here is compiler-required, not stylistic: every case below builds a TCA
// `TestStore`, whose `init` and `state` accessor are main-actor-isolated. It is applied
// per member rather than to the suite so the type's `DownloadFeatureTestCase` conformance
// stays nonisolated — a main-actor conformance cannot be used from the `@Sendable`
// dependency closures these stores install.
@Suite(.isolatedAppStorage)
struct DownloadObserverReadingTests: DownloadFeatureTestCase {
    @MainActor
    @Test
    func testReadingReducerLocalSourceWithoutGalleryStateDoesNotStayLoading() async throws {
        let gid = "700001"
        let title = "Offline Gallery"
        let folderURL = FileUtil.downloadsDirectoryURL
            .appending(path: "[\(gid)_token] \(title)", directoryHint: .isDirectory)
        let localPageURLs = [
            1: folderURL.appending(path: "123_token_1.jpg"),
            2: folderURL.appending(path: "123_token_2.jpg")
        ]
        let download = sampleDownload(
            gid: gid, title: title, status: .completed, pageCount: 2, completedPageCount: 2,
            folderURL: folderURL, localPageURLs: localPageURLs
        )
        let manifest = try sampleManifest(gid: download.gid, title: download.title)
        let store = TestStore(
            initialState: ReadingReducer.State(
                gallery: .preview, contentSource: .local(download: download, manifest: manifest)
            )
        ) {
            ReadingReducer()
        } withDependencies: {
            $0.analyticsClient = .noop
            $0.clipboardClient = .noop
            $0.cookieClient = .noop
            $0.downloadClient = .noop
            $0.hapticsClient = .noop
            $0.imageClient = .noop
        }
        store.exhaustivity = .off
        defer { removeTemporaryItem(at: folderURL) }
        try FileManager.default.createDirectory(
            at: folderURL,
            withIntermediateDirectories: true
        )
        try Data([0x01]).write(
            to: folderURL.appending(path: "123_token_1.jpg"),
            options: .atomic
        )
        try Data([0x02]).write(
            to: folderURL.appending(path: "123_token_2.jpg"),
            options: .atomic
        )

        // State.init applies the local source and seeds the resume page at construction, so the reader
        // is already offline-seeded — there is no separate restore step.
        #expect(store.state.gallery == download.gallery)
        #expect(store.state.language == manifest.language)
        #expect(store.state.localPageURLs == [
            1: folderURL.appending(path: "123_token_1.jpg"),
            2: folderURL.appending(path: "123_token_2.jpg")
        ])
        // No saved progress opens on the first page (the reader's page counts from 1 since 18-07).
        #expect(store.state.readingProgress == 1)
        await store.finish()
    }

    @MainActor
    @Test
    func testReadingReducerDoesNotReloadLocalPagesWhenOnlyOtherGalleryChanges() async {
        let gallery = sampleGallery()
        let relevantDownload = sampleDownload(gid: gallery.gid, title: gallery.title, status: .completed)
        let otherDownload = sampleDownload(gid: "900001", title: "Other Gallery", status: .queued)
        let updatedOtherDownload = sampleDownload(
            gid: otherDownload.gid, title: otherDownload.title,
            status: .downloading, pageCount: 12, completedPageCount: 4
        )
        let (stream, continuation) = makeObserverStream()
        let loadCount = LockedBox(0)

        let initialState = ReadingReducer.State(gallery: gallery, contentSource: .remote)

        let store = makeReadingStoreWithLoadCount(
            initialState: initialState, stream: stream,
            expectedGID: gallery.gid, loadCount: loadCount
        )

        await store.send(.observeDownloads(gallery.gid))
        continuation.yield([relevantDownload, otherDownload])
        await store.receive(\.observeDownloadsDone, [relevantDownload])
        await store.receive(\.loadLocalPageURLs, gallery.gid)
        await store.receive(\.loadLocalPageURLsDone)
        #expect(loadCount.value == 1)

        continuation.yield([relevantDownload, updatedOtherDownload])
        await sleepIgnoringCancellation(for: .milliseconds(50))
        #expect(loadCount.value == 1)

        continuation.finish()
        await store.finish()
    }

    @MainActor
    @Test
    func testPreviewsReducerDoesNotReloadLocalPreviewsWhenOnlyOtherGalleryChanges() async {
        let gallery = sampleGallery()
        let relevantDownload = sampleDownload(gid: gallery.gid, title: gallery.title, status: .completed)
        let otherDownload = sampleDownload(gid: "900002", title: "Other Preview Gallery", status: .queued)
        let updatedOtherDownload = sampleDownload(
            gid: otherDownload.gid, title: otherDownload.title,
            status: .paused, pageCount: 12, completedPageCount: 2
        )
        let (stream, continuation) = makeObserverStream()
        let loadCount = LockedBox(0)

        let initialState = PreviewsReducer.State(gallery: gallery)

        let store = makePreviewsStoreWithLoadCount(
            initialState: initialState, stream: stream,
            expectedGID: gallery.gid, loadCount: loadCount
        )

        await store.send(.observeDownloads(gallery.gid))
        continuation.yield([relevantDownload, otherDownload])
        await store.receive(\.observeDownloadsDone, [relevantDownload])
        await store.receive(\.loadLocalPreviewURLs, gallery.gid)
        await store.receive(\.loadLocalPreviewURLsDone)
        #expect(loadCount.value == 1)

        continuation.yield([relevantDownload, updatedOtherDownload])
        await sleepIgnoringCancellation(for: .milliseconds(50))
        #expect(loadCount.value == 1)

        continuation.finish()
        await store.finish()
    }

}

// MARK: - Store Factory Helpers

private extension DownloadObserverReadingTests {
    func makeObserverStream()
        -> (stream: AsyncStream<[DownloadedGallery]>, continuation: AsyncStream<[DownloadedGallery]>.Continuation) {
        var continuation: AsyncStream<[DownloadedGallery]>.Continuation!
        let stream = AsyncStream<[DownloadedGallery]> { continuation = $0 }
        return (stream, continuation)
    }

    @MainActor
    func makeReadingStoreWithLoadCount(
        initialState: ReadingReducer.State,
        stream: AsyncStream<[DownloadedGallery]>,
        expectedGID: String,
        loadCount: LockedBox<Int>
    ) -> TestStoreOf<ReadingReducer> {
        let store = TestStore(
            initialState: initialState,
            reducer: ReadingReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.clipboardClient = .noop
                $0.cookieClient = .noop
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
                $0.downloadClient.loadLocalPageURLs = { gid in
                    #expect(gid == expectedGID)
                    loadCount.value += 1
                    return [:]
                }
                $0.hapticsClient = .noop
                $0.imageClient = .noop
            }
        )
        store.exhaustivity = .off
        return store
    }

    @MainActor
    func makePreviewsStoreWithLoadCount(
        initialState: PreviewsReducer.State,
        stream: AsyncStream<[DownloadedGallery]>,
        expectedGID: String,
        loadCount: LockedBox<Int>
    ) -> TestStoreOf<PreviewsReducer> {
        let store = TestStore(
            initialState: initialState,
            reducer: PreviewsReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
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
                $0.downloadClient.loadLocalPageURLs = { gid in
                    #expect(gid == expectedGID)
                    loadCount.value += 1
                    return [:]
                }
                $0.hapticsClient = .noop
            }
        )
        store.exhaustivity = .off
        return store
    }
}
