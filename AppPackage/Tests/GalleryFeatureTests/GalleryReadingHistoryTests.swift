import AnalyticsClient
import AppLaunchAutomationClient
import AppModels
import ComposableArchitecture
import DownloadClient
import Foundation
import GalleryClient
@testable import GalleryFeature
import HapticsClient
import ReadingFeature
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct GalleryReadingHistoryTests {
    private static let initialDate = Date(timeIntervalSince1970: 1_000)
    private static let middleDate = Date(timeIntervalSince1970: 2_000)
    private static let laterDate = Date(timeIntervalSince1970: 3_000)

    @MainActor
    @Test
    func directCoverOpenRecordsFreshGalleryAndBumpsStaleGallery() async throws {
        let freshGallery = makeGallery(gid: "42", token: "tok42")
        let freshDownload = makeDownload(for: freshGallery)
        let freshStore = makeGalleryReadingStore(now: Self.middleDate) {
            $0.downloadClient.loadManifest = { _ in (freshDownload, freshDownload.manifest) }
        }

        await freshStore.send(.open(freshGallery))
        await freshStore.receive(\.openDone)
        await freshStore.receive(\.reader.presented.onPresented)

        @Shared(.galleryHistory) var history
        #expect(history.map(\.gid) == ["42"])
        let freshEntry = try #require(history.first)
        #expect(freshEntry.lastOpenDate == Self.middleDate)
        await freshStore.send(.reader(.dismiss))
        await freshStore.finish()

        let newerGallery = makeGallery(gid: "99", token: "tok99")
        $history.withLock {
            $0.updateReadingProgress(
                gid: freshGallery.id, token: freshGallery.token, progress: 6, date: Self.middleDate
            )
            $0.recordGalleryOpen(gid: newerGallery.id, token: newerGallery.token, date: Self.middleDate)
        }
        #expect(history.map(\.gid) == ["99", "42"])

        let staleStore = makeGalleryReadingStore(now: Self.laterDate) {
            $0.downloadClient.loadManifest = { _ in (freshDownload, freshDownload.manifest) }
        }
        await staleStore.send(.open(freshGallery))
        await staleStore.receive(\.openDone)
        await staleStore.receive(\.reader.presented.onPresented)

        #expect(history.map(\.gid) == ["42", "99"])
        let bumpedEntry = try #require(history.first)
        #expect(bumpedEntry.lastOpenDate == Self.laterDate)
        #expect(bumpedEntry.readingProgress == 6)
        await staleStore.send(.reader(.dismiss))
        await staleStore.finish()
    }

    @MainActor
    @Test
    func inlinePreviewThumbnailOpenBumpsStaleGalleryAndPreservesSelectedPage() async throws {
        let staleGallery = makeGallery(gid: "42", token: "tok42")
        let newerGallery = makeGallery(gid: "99", token: "tok99")
        let download = makeDownload(for: staleGallery)

        @Shared(.galleryHistory) var history
        $history.withLock {
            $0.recordGalleryOpen(gid: staleGallery.id, token: staleGallery.token, date: Self.initialDate)
            $0.updateReadingProgress(
                gid: staleGallery.id, token: staleGallery.token, progress: 2, date: Self.initialDate
            )
            $0.recordGalleryOpen(gid: newerGallery.id, token: newerGallery.token, date: Self.middleDate)
        }

        var state = GalleryReducer.State(gallery: staleGallery, usesMacWindowRouting: false)
        state.galleryDetail = .preview
        let store = TestStore(
            initialState: state,
            reducer: GalleryReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.appLaunchAutomationClient = .none
                $0.date = .constant(Self.laterDate)
                $0.downloadClient = .noop
                $0.downloadClient.loadManifest = { _ in (download, download.manifest) }
                $0.hapticsClient = .noop
            }
        )
        store.exhaustivity = .off

        await store.send(.updateReadingProgress(5))
        await store.send(.openReading)
        await store.receive(\.openReadingDone)
        await store.receive(\.destination.presented.reading.onPresented)

        #expect(history.map(\.gid) == ["42", "99"])
        let entry = try #require(history.first)
        #expect(entry.lastOpenDate == Self.laterDate)
        #expect(entry.readingProgress == 5)
        #expect(store.state.destination?.reading?.readingProgress == 5)
        await store.send(.destination(.dismiss))
        await store.finish()
    }

    @MainActor
    @Test
    func previewsGridThumbnailOpenBumpsStaleGalleryAndPreservesSelectedPage() async throws {
        let staleGallery = makeGallery(gid: "42", token: "tok42")
        let newerGallery = makeGallery(gid: "99", token: "tok99")
        let download = makeDownload(for: staleGallery)

        @Shared(.galleryHistory) var history
        $history.withLock {
            $0.recordGalleryOpen(gid: staleGallery.id, token: staleGallery.token, date: Self.initialDate)
            $0.updateReadingProgress(
                gid: staleGallery.id, token: staleGallery.token, progress: 2, date: Self.initialDate
            )
            $0.recordGalleryOpen(gid: newerGallery.id, token: newerGallery.token, date: Self.middleDate)
        }

        let store = TestStore(
            initialState: PreviewsReducer.State(gallery: staleGallery, usesMacWindowRouting: false),
            reducer: PreviewsReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.appLaunchAutomationClient = .none
                $0.date = .constant(Self.laterDate)
                $0.downloadClient = .noop
                $0.downloadClient.loadManifest = { _ in (download, download.manifest) }
                $0.hapticsClient = .noop
            }
        )
        store.exhaustivity = .off

        await store.send(.updateReadingProgress(8))
        await store.send(.openReading(8))
        await store.receive(\.openReadingDone)
        await store.receive(\.destination.presented.reading.onPresented)

        #expect(history.map(\.gid) == ["42", "99"])
        let entry = try #require(history.first)
        #expect(entry.lastOpenDate == Self.laterDate)
        #expect(entry.readingProgress == 8)
        #expect(store.state.destination?.reading?.readingProgress == 8)
        await store.send(.destination(.dismiss))
        await store.finish()
    }
}

private extension GalleryReadingHistoryTests {
    func makeGallery(gid: String, token: String) -> Gallery {
        Gallery(
            gid: gid, token: token, title: "Gallery \(gid)", rating: 0, tags: [],
            category: .manga, uploader: "", pageCount: 20, postedDate: .distantPast,
            coverURL: nil, galleryURL: nil
        )
    }

    func makeDownload(for gallery: Gallery) -> DownloadedGallery {
        let pages = Dictionary(uniqueKeysWithValues: (1...gallery.pageCount).map({ ($0, "hash\($0)") }))
        let manifest = DownloadManifest(
            gid: gallery.gid, host: .ehentai, token: gallery.token, title: gallery.title, jpnTitle: nil,
            category: gallery.category, language: .english, remoteCoverURL: nil, uploader: nil, tags: [],
            postedDate: .distantPast, rating: 0, pages: pages
        )
        return DownloadedGallery(
            manifest: manifest,
            folderURL: URL(filePath: "/tmp/gallery-reading-history-test-\(gallery.gid)"),
            folderName: "Test",
            localCoverURL: nil,
            localPageURLs: [:],
            modificationDate: nil,
            displayStatus: .completed
        )
    }

    @MainActor
    func makeGalleryReadingStore(
        now: Date,
        dependencies: @escaping (inout DependencyValues) -> Void
    ) -> TestStoreOf<GalleryReadingReducer> {
        let store = TestStore(
            initialState: GalleryReadingReducer.State(usesMacWindowRouting: false),
            reducer: GalleryReadingReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.appLaunchAutomationClient = .none
                $0.date = .constant(now)
                $0.downloadClient = .noop
                $0.galleryClient = .noop
                $0.hapticsClient = .noop
                $0.uuid = .incrementing
                dependencies(&$0)
            }
        )
        store.exhaustivity = .off
        return store
    }
}
