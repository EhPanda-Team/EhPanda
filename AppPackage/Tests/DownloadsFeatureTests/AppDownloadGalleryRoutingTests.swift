import AnalyticsClient
@testable import AppFeature
import AppLaunchAutomationClient
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import DownloadsFeature
import Foundation
import GalleryClient
import GalleryFeature
import HapticsClient
import SettingFeature
import SwiftUI
import Testing
import TestingSupport

// A tapped download asks the app root to open its detail, and the root routes it by the window's
// size classes: a window regular in both dimensions presents it modally, any other pushes it onto
// the Downloads stack. Either way the detail is seeded from the download, so it renders offline.
// `@MainActor` sits on members so the `DownloadFeatureTestCase` conformance stays nonisolated.
@Suite(.isolatedAppStorage)
struct AppDownloadGalleryRoutingTests: DownloadFeatureTestCase {
    #if !os(macOS)
    @MainActor
    @Test
    func aRegularWindowPresentsTheDownloadModally() async {
        let download = sampleDownload(gid: "123456", title: "Completed Gallery", status: .completed)
        let store = makeStore(download: download, window: .init(horizontal: .regular, vertical: .regular))
        store.dependencies.galleryClient.fetchGalleryDetail =
            GalleryClient.failing(.networkingFailed).fetchGalleryDetail

        await store.send(.downloads(.galleryTapped(download.gid)))
        await store.receive(\.downloads.delegate.openGalleryDetail, download)
        await store.receive(\.presentation.presentGalleryDetail)
        await store.receive(\.presentation.gallery.gallery.fetchGalleryDetailDone)
        await store.skipReceivedActions(strict: false)
        await store.skipInFlightEffects(strict: false)

        #expect(store.state.presentationState.gallery?.gallery.downloadBadge?.status == .completed)
        #expect(store.state.downloadsState.path.isEmpty)
        #expect(store.state.presentationState.gallery?.gallery.loadingState == .failed(.networkingFailed))
    }
    #endif

    @MainActor
    @Test(arguments: [
        WindowSizeClasses(horizontal: .compact, vertical: .regular),
        WindowSizeClasses(horizontal: .regular, vertical: .compact)
    ])
    func aWindowCompactInEitherDimensionPushesTheDownload(_ window: WindowSizeClasses) async throws {
        let download = sampleDownload(gid: "123456", title: "Completed Gallery", status: .completed)
        let store = makeStore(download: download, window: window)
        store.dependencies.galleryClient.fetchGalleryDetail =
            GalleryClient.failing(.networkingFailed).fetchGalleryDetail

        await store.send(.downloads(.galleryTapped(download.gid)))
        await store.receive(\.downloads.delegate.openGalleryDetail, download)
        await store.receive(\.downloads.pushGalleryDetail, download)
        #expect(store.state.downloadsState.path.count == 1)
        let id = try #require(store.state.downloadsState.path.ids.first)
        await store.receive(\.downloads.path[id: id].gallery.fetchGalleryDetailDone)
        await store.skipReceivedActions(strict: false)
        await store.skipInFlightEffects(strict: false)

        #expect(store.state.downloadsState.path.count == 1)
        #expect(store.state.presentationState.gallery == nil)
        #expect(store.state.downloadsState.path.first?.gallery?.loadingState == .failed(.networkingFailed))
    }
}

private extension AppDownloadGalleryRoutingTests {
    @MainActor
    func makeStore(download: DownloadedGallery, window: WindowSizeClasses) -> TestStoreOf<AppReducer> {
        var initialState = AppReducer.State()
        initialState.settingState.hasLoadedInitialSetting = true
        initialState.windowSizeClasses = window
        initialState.downloadsState.downloads = [download]

        let store = TestStore(
            initialState: initialState,
            reducer: AppReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.appLaunchAutomationClient = .none
                $0.cookieClient = .noop
                $0.date = .constant(Date(timeIntervalSince1970: 0))
                $0.downloadClient = .noop
                // The opened detail observes the library, which still holds the download, so the
                // badge it was seeded with stays in place.
                $0.downloadClient.observeDownloads = {
                    .init { continuation in
                        continuation.yield([download])
                        continuation.finish()
                    }
                }
                $0.hapticsClient = .noop
            }
        )
        store.exhaustivity = .off(showSkippedAssertions: false)
        return store
    }
}
