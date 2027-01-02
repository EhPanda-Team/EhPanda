import AnalyticsClient
import AppModels
import ComposableArchitecture
import DownloadClient
@testable import DownloadsFeature
import Foundation
import HapticsClient
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct DownloadsSkeletonHydrateTests: DownloadFeatureTestCase {
    @Test
    func showsInitialSkeletonOnlyWhenEmptyAndLoading() {
        #expect(DownloadsView.showsInitialSkeleton(loadingState: .loading, downloadsIsEmpty: true))
        #expect(!DownloadsView.showsInitialSkeleton(loadingState: .loading, downloadsIsEmpty: false))
        #expect(!DownloadsView.showsInitialSkeleton(loadingState: .idle, downloadsIsEmpty: true))
        #expect(!DownloadsView.showsInitialSkeleton(loadingState: .idle, downloadsIsEmpty: false))
        #expect(!DownloadsView.showsInitialSkeleton(loadingState: .failed(.unknown), downloadsIsEmpty: true))
        #expect(!DownloadsView.showsInitialSkeleton(loadingState: .failed(.unknown), downloadsIsEmpty: false))
    }

    @MainActor
    @Test
    func initialHydrationClearsSkeletonAndProgressOrRefreshNeverRevertsToSkeleton() async {
        let initialDownload = sampleDownload(
            gid: "4001",
            title: "Hydrated Gallery",
            status: .downloading,
            pageCount: 10,
            completedPageCount: 1
        )
        let progressedDownload = sampleDownload(
            gid: "4001",
            title: "Hydrated Gallery",
            status: .downloading,
            pageCount: 10,
            completedPageCount: 4
        )
        let fetchGate = AsyncStream<Void>.makeStream()
        let observeStream = AsyncStream<[DownloadedGallery]>.makeStream()

        var downloadClient = DownloadClient()
        downloadClient.fetchDownloads = {
            for await _ in fetchGate.stream {
                break
            }
            return [initialDownload]
        }
        downloadClient.observeDownloads = { observeStream.stream }
        downloadClient.refreshDownloads = {}
        downloadClient.fetchFolders = { ["Default"] }

        let store = TestStore(initialState: DownloadsReducer.State(), reducer: DownloadsReducer.init) {
            $0.analyticsClient = .noop
            $0.downloadClient = downloadClient
            $0.hapticsClient = .noop
        }

        #expect(
            DownloadsView.showsInitialSkeleton(
                loadingState: store.state.loadingState,
                downloadsIsEmpty: store.state.downloads.isEmpty
            )
        )

        let presented = await store.send(.onPresented) {
            $0.hasLoadedInitialDownloads = true
        }
        await store.receive(\.fetchDownloads)
        await store.receive(\.observeDownloads)
        await store.receive(\.fetchFolders)
        await store.receive(\.fetchFoldersDone) {
            $0.folders = ["Default"]
        }

        #expect(
            DownloadsView.showsInitialSkeleton(
                loadingState: store.state.loadingState,
                downloadsIsEmpty: store.state.downloads.isEmpty
            )
        )

        fetchGate.continuation.yield(())
        fetchGate.continuation.finish()

        await store.receive(\.fetchDownloadsDone) {
            $0.downloads = [initialDownload]
            $0.loadingState = .idle
        }
        #expect(
            !DownloadsView.showsInitialSkeleton(
                loadingState: store.state.loadingState,
                downloadsIsEmpty: store.state.downloads.isEmpty
            )
        )

        // Active download progress ticks update the row without entering `.loading`.
        observeStream.continuation.yield([progressedDownload])
        await store.receive(\.observeDownloadsDone) {
            $0.downloads = [progressedDownload]
        }
        #expect(store.state.loadingState == .idle)
        #expect(
            !DownloadsView.showsInitialSkeleton(
                loadingState: store.state.loadingState,
                downloadsIsEmpty: store.state.downloads.isEmpty
            )
        )

        // Manual refresh keeps rows visible and never reverts `loadingState` to `.loading`.
        await store.send(.refreshDownloads)
        await store.receive(\.refreshDownloadsDone)
        await store.receive(\.fetchFolders)
        await store.receive(\.fetchFoldersDone)
        #expect(store.state.loadingState == .idle)
        #expect(store.state.downloads == [progressedDownload])
        #expect(
            !DownloadsView.showsInitialSkeleton(
                loadingState: store.state.loadingState,
                downloadsIsEmpty: store.state.downloads.isEmpty
            )
        )

        // Live filters returning no matching items keep `downloads` populated and never show skeletons.
        await store.send(\.binding.keyword, "unmatched-query") {
            $0.keyword = "unmatched-query"
        }
        #expect(store.state.filteredDownloads.isEmpty)
        #expect(
            !DownloadsView.showsInitialSkeleton(
                loadingState: store.state.loadingState,
                downloadsIsEmpty: store.state.downloads.isEmpty
            )
        )

        observeStream.continuation.finish()
        await presented.finish()
        await store.finish()
    }

    @MainActor
    @Test
    func emptyManifestHydrationTransitionsToIdleWithoutLeavingSkeleton() async {
        var downloadClient = DownloadClient()
        downloadClient.fetchDownloads = { [] }
        downloadClient.observeDownloads = {
            AsyncStream { continuation in
                continuation.finish()
            }
        }
        downloadClient.fetchFolders = { [] }

        let store = TestStore(initialState: DownloadsReducer.State(), reducer: DownloadsReducer.init) {
            $0.analyticsClient = .noop
            $0.downloadClient = downloadClient
            $0.hapticsClient = .noop
        }

        await store.send(.onPresented) {
            $0.hasLoadedInitialDownloads = true
        }
        await store.receive(\.fetchDownloads)
        await store.receive(\.observeDownloads)
        await store.receive(\.fetchFolders)
        await store.receive(\.fetchDownloadsDone) {
            $0.loadingState = .idle
        }
        await store.receive(\.fetchFoldersDone)
        await store.finish()

        #expect(store.state.downloads.isEmpty)
        #expect(store.state.loadingState == .idle)
        #expect(
            !DownloadsView.showsInitialSkeleton(
                loadingState: store.state.loadingState,
                downloadsIsEmpty: store.state.downloads.isEmpty
            )
        )
    }
}
