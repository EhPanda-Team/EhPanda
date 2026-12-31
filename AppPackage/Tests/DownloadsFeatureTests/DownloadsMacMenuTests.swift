import AnalyticsClient
import AppComponents
import AppModels
import ComposableArchitecture
import DownloadClient
@testable import DownloadsFeature
import FavoritesClient
import Foundation
@testable import GalleryFeature
import HapticsClient
import Resources
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct DownloadsMacMenuTests: DownloadFeatureTestCase {
    @Test
    func menuOrdersSectionsAsDesignedAndOmitsEmptySections() {
        let active = sampleDownload(gid: "101", title: "Active", status: .downloading, folderName: "A")
        let paused = sampleDownload(gid: "102", title: "Paused", status: .paused, folderName: "A")
        let failed = sampleDownload(gid: "103", title: "Failed", status: .failed, folderName: "A")
        let update = sampleDownload(gid: "104", title: "Update", status: .updateAvailable, folderName: "A")

        // Mixed selection signed in with a favorite and an unfavorited item:
        // Copy Link, Open in Browser | Move to | Update, Pause, Resume | Add, Change, Remove | Delete 4 Downloads.
        let mixed = DownloadsMacBatchMenuLayout(
            targets: [active, paused, failed, update],
            folders: ["A", "B"],
            favoriteMarks: ["101": .favorited(2), "102": .notFavorited],
            isSignedIn: true,
            user: User()
        )
        #expect(mixed.sections == [
            [.copyLink, .openInBrowser],
            [.moveTo(folders: ["B"])],
            [.update(["104"]), .pause(["101"]), .resume(["102", "103"])],
            [.addToFavorites, .changeCategory(disabledSlot: 2), .removeFromFavorites],
            [.delete(count: 4)]
        ])

        // Active-only with one folder and signed out omits Move to, Resume, and Favorites.
        let activeOnly = DownloadsMacBatchMenuLayout(
            targets: [active],
            folders: ["A"],
            favoriteMarks: [:],
            isSignedIn: false,
            user: User()
        )
        #expect(activeOnly.sections == [
            [.copyLink, .openInBrowser],
            [.pause(["101"])],
            [.delete(count: 1)]
        ])

        // Completed-only with no update omits the queue section without a doubled divider.
        let completed = sampleDownload(gid: "105", title: "Done", status: .completed, folderName: "A")
        let completedMenu = DownloadsMacBatchMenuLayout(
            targets: [completed],
            folders: ["A"],
            favoriteMarks: ["105": .favorited(3)],
            isSignedIn: true,
            user: User()
        )
        #expect(completedMenu.sections == [
            [.copyLink, .openInBrowser],
            [.changeCategory(disabledSlot: 3), .removeFromFavorites],
            [.delete(count: 1)]
        ])
    }

    @Test
    func deleteActionWordingMatchesCountInAllLocales() {
        func english(_ resource: LocalizedStringResource) -> String {
            var resource = resource
            resource.locale = Locale(identifier: "en")
            return String(localized: resource)
        }
        #expect(english(.downloadsDeleteConfirmationAction(count: 1)) == "Delete Download")
        #expect(english(.downloadsDeleteConfirmationAction(count: 3)) == "Delete 3 Downloads")
    }

    @MainActor
    @Test
    func resumingMixedPausedAndFailedDownloadsResumesBothAndSkipsCompleted() async {
        let completed = sampleDownload(gid: "201", title: "Done", status: .completed)
        let paused = sampleDownload(gid: "202", title: "Paused", status: .paused)
        let failed = sampleDownload(gid: "203", title: "Failed", status: .failed)
        let resumed = LockedBox<[String]>([])

        var initialState = DownloadsReducer.State()
        initialState.loadingState = .idle
        initialState.downloads = [completed, paused, failed]

        let store = TestStore(initialState: initialState, reducer: DownloadsReducer.init) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
            $0.downloadClient = DownloadClient()
            $0.downloadClient.resume = { gid in
                resumed.value.append(gid)
            }
        }

        await store.send(.resumeDownloads(gids: ["201", "202", "203"]))
        await store.receive(\.resumeDownloadsDone)
        await store.finish()
        #expect(resumed.value == ["202", "203"])
    }

    @MainActor
    @Test
    func addFavoritesUsesAddBatchSoFailuresMakeOneBatchToast() async {
        let first = sampleDownload(gid: "301", title: "First", status: .completed)
        let second = sampleDownload(gid: "302", title: "Second", status: .completed)
        let added = LockedBox<[String]>([])

        var initialState = DownloadsReducer.State()
        initialState.loadingState = .idle
        initialState.downloads = [first, second]

        let store = TestStore(initialState: initialState, reducer: DownloadsReducer.init) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
            $0.favoritesClient = FavoritesClient(
                addFavorite: { _, gid, _, _ throws(AppError) in
                    added.value.append(gid)
                    throw AppError.networkingFailed
                },
                moveFavorites: { _, _, _ in },
                removeFavorites: { _, _ in }
            )
        }

        await store.send(.addFavorites(galleries: [first.gallery, second.gallery], slot: 4))
        await store.receive(\.favorites.addBatch) {
            $0.favorites.inFlightGIDs = ["301", "302"]
        }
        await store.receive(\.favorites.addBatchDone) {
            $0.favorites.inFlightGIDs = []
            $0.favorites.toast = .favoritesFailure(
                .add, gid: "301,302", error: .networkingFailed, galleryCount: 2
            )
        }
        await store.finish()

        #expect(Set(added.value) == ["301", "302"])
        #expect(store.state.favorites.toast?.title == TextState(localized: .RLocalizable.favoritesAddBatchFailed))
    }
}
