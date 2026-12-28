import AnalyticsClient
@testable import AppFeature
import AppLaunchAutomationClient
import AppModels
import ComposableArchitecture
import DownloadClient
@testable import DownloadsFeature
import Foundation
import HapticsClient
import ReadingFeature
import Sharing
import Testing
import TestingSupport

// `@MainActor` here is compiler-required, not stylistic: every case below builds a TCA
// `TestStore`, whose `init` and `state` accessor are main-actor-isolated. It is applied
// per member rather than to the suite so the type's `DownloadFeatureTestCase` conformance
// stays nonisolated — a main-actor conformance cannot be used from the `@Sendable`
// dependency closures these stores install.
@Suite(.isolatedAppStorage)
struct DownloadsReducerReadingDismissTests {
    @MainActor
    @Test
    func readingDismissClearsDestination() async {
        var initialState = DownloadsReducer.State(usesMacWindowRouting: false)
        initialState.destination = .reading(.init(gallery: .preview, contentSource: .remote))

        let store = TestStore(
            initialState: initialState,
            reducer: DownloadsReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.hapticsClient = .noop
            }
        )
        store.exhaustivity = .off

        await store.send(.destination(.presented(.reading(.onPerformDismiss))))
        await store.receive(\.destination.dismiss)

        #expect(store.state.destination == nil)
    }

    @MainActor
    @Test
    func openReadingRecordsStaleDownloadedGalleryAtFrontOfHistory() async throws {
        let initialDate = Date(timeIntervalSince1970: 1_000)
        let middleDate = Date(timeIntervalSince1970: 2_000)
        let laterDate = Date(timeIntervalSince1970: 3_000)
        let manifest = DownloadManifest(
            gid: "42", host: .ehentai, token: "tok42", title: "Offline", jpnTitle: nil,
            category: .manga, language: .english, remoteCoverURL: nil, uploader: nil, tags: [],
            postedDate: .distantPast, rating: 0,
            pages: Dictionary(uniqueKeysWithValues: (1...10).map({ ($0, "hash\($0)") }))
        )
        let download = DownloadedGallery(
            manifest: manifest,
            folderURL: URL(filePath: "/tmp/downloads-reading-history-test"),
            folderName: "Test",
            localCoverURL: nil,
            localPageURLs: [:],
            modificationDate: nil,
            displayStatus: .completed
        )

        @Shared(.galleryHistory) var history
        $history.withLock {
            $0.recordGalleryOpen(gid: "42", token: "tok42", date: initialDate)
            $0.updateReadingProgress(gid: "42", token: "tok42", progress: 4, date: initialDate)
            $0.recordGalleryOpen(gid: "99", token: "tok99", date: middleDate)
        }

        let store = TestStore(
            initialState: DownloadsReducer.State(usesMacWindowRouting: false),
            reducer: DownloadsReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.appLaunchAutomationClient = .none
                $0.date = .constant(laterDate)
                $0.downloadClient = .noop
                $0.downloadClient.loadManifest = { _ in (download, manifest) }
                $0.hapticsClient = .noop
            }
        )
        store.exhaustivity = .off

        await store.send(.openReading("42"))
        await store.receive(\.openReadingDone)
        await store.receive(\.destination.presented.reading.onPresented)

        #expect(history.map(\.gid) == ["42", "99"])
        let entry = try #require(history.first)
        #expect(entry.lastOpenDate == laterDate)
        #expect(entry.readingProgress == 4)
        await store.send(.destination(.dismiss))
        await store.finish()
    }
}
