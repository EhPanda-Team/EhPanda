import AnalyticsClient
import AppModels
import AppTools
import ComposableArchitecture
import DownloadClient
@testable import DownloadsFeature
import Foundation
import HapticsClient
import Testing
import TestingSupport

/// Select mode of the downloads list on iPhone and iPad: entering and leaving it, what each of Pause, Resume and Delete
/// applies to, and what is left of the selection after each.
@Suite(.isolatedAppStorage)
struct DownloadsSelectionModeTests: DownloadFeatureTestCase {
    @MainActor
    @Test
    func selectNeedsAListedDownload() async {
        let store = makeStore(downloads: [])
        await store.send(.selectTapped)

        // A search that shows nothing leaves nothing to select either.
        let searched = makeStore()
        await searched.send(\.binding.keyword, "No such gallery") {
            $0.keyword = "No such gallery"
        }
        await searched.send(.selectTapped)
    }

    @MainActor
    @Test
    func selectToggleSelectAllAndEnd() async {
        let store = makeStore()

        await store.send(.selectTapped) {
            $0.selection = GallerySelection(isActive: true)
        }
        await store.send(.toggleSelection(gid: "1")) {
            $0.selection = GallerySelection(isActive: true, selectedIDs: ["1"], anchorID: "1")
        }
        await store.send(.toggleSelection(gid: "3")) {
            $0.selection = GallerySelection(isActive: true, selectedIDs: ["1", "3"], anchorID: "3")
        }
        await store.send(.toggleSelection(gid: "1")) {
            $0.selection = GallerySelection(isActive: true, selectedIDs: ["3"], anchorID: "1")
        }
        // A gallery that is not listed cannot be chosen.
        await store.send(.toggleSelection(gid: "9"))

        await store.send(.toggleSelectAll) {
            $0.selection = GallerySelection(isActive: true, selectedIDs: ["1", "2", "3", "4"], anchorID: "1")
        }
        await store.send(.toggleSelectAll) {
            $0.selection = GallerySelection(isActive: true)
        }
        await store.send(.endSelection) {
            $0.selection = GallerySelection()
        }
        // Outside select mode neither changes anything.
        await store.send(.toggleSelection(gid: "1"))
        await store.send(.toggleSelectAll)
        await store.send(.pauseSelectionTapped)
        await store.send(.resumeSelectionTapped)
        await store.send(.deleteSelectionTapped)
    }

    @MainActor
    @Test
    func selectAllCoversOnlyWhatTheFolderAndTheSearchShow() async {
        var downloads = everyStatus
        downloads.append(sampleDownload(gid: "9", title: "Elsewhere 3", status: .completed, folderName: "Other"))
        var initialState = DownloadsReducer.State()
        initialState.loadingState = .idle
        initialState.downloads = downloads
        initialState.folderFilter = .folder("Folder")
        initialState.keyword = "3"
        let store = TestStore(initialState: initialState, reducer: DownloadsReducer.init) {
            $0.analyticsClient = .noop
        }

        await store.send(.selectTapped) {
            $0.selection = GallerySelection(isActive: true)
        }
        await store.send(.toggleSelectAll) {
            $0.selection = GallerySelection(isActive: true, selectedIDs: ["3"], anchorID: "3")
        }
    }

    @MainActor
    @Test
    func selectOnAGalleryStartsSelectModeWithItChosen() async {
        let store = makeStore()

        // A gallery that is not listed starts nothing.
        await store.send(.selectGalleryTapped(gid: "9"))
        await store.send(.selectGalleryTapped(gid: "2")) {
            $0.selection = GallerySelection(isActive: true, selectedIDs: ["2"], anchorID: "2")
        }
        // While selecting, it leaves the selection as it is.
        await store.send(.selectGalleryTapped(gid: "3"))
    }

    @MainActor
    @Test
    func aGalleryStillBeingOpenedDoesNotComeUpOverTheSelection() async {
        let requestID = UUID()
        var initialState = DownloadsReducer.State()
        initialState.loadingState = .idle
        initialState.downloads = everyStatus
        initialState.readingRequestID = requestID
        let store = TestStore(initialState: initialState, reducer: DownloadsReducer.init) {
            $0.analyticsClient = .noop
        }

        await store.send(.selectTapped) {
            $0.readingRequestID = nil
            $0.selection = GallerySelection(isActive: true)
        }
        await store.send(.openReadingDone(requestID: requestID, gid: "1", result: .failure(.unknown)))
    }

    // MARK: Leaving the mode

    @MainActor
    @Test
    func anotherFolderEndsTheModeAndTheSameFolderAgainDoesNot() async {
        let store = makeStore(selected: ["1"])
        await store.send(\.binding.folderFilter, .all)

        await store.send(\.binding.folderFilter, .folder("Folder")) {
            $0.folderFilter = .folder("Folder")
            $0.selection = GallerySelection()
        }
        await store.send(.selectTapped) {
            $0.selection = GallerySelection(isActive: true)
        }
        // `AppReducer` sends the shown folder again on every visit of the page.
        await store.send(\.binding.folderFilter, .folder("Folder"))
    }

    @MainActor
    @Test
    func anotherSearchEndsTheModeAndTheSameTextAgainDoesNot() async {
        let store = makeStore(selected: ["1"])
        await store.send(\.binding.keyword, "")

        await store.send(\.binding.keyword, "Batch") {
            $0.keyword = "Batch"
            $0.selection = GallerySelection()
        }
    }

    @MainActor
    @Test
    func theShownFolderGoingAwayEndsTheMode() async {
        var initialState = DownloadsReducer.State()
        initialState.loadingState = .idle
        initialState.downloads = everyStatus
        initialState.folders = ["Folder"]
        initialState.folderFilter = .folder("Folder")
        initialState.selection = GallerySelection(isActive: true, selectedIDs: ["1"], anchorID: "1")
        let store = TestStore(initialState: initialState, reducer: DownloadsReducer.init) {
            $0.analyticsClient = .noop
        }

        await store.send(.fetchFoldersDone([])) {
            $0.folders = []
            $0.folderFilter = .all
            $0.selection = GallerySelection()
        }
    }

    // MARK: The list changing underneath

    @MainActor
    @Test
    func aDownloadThatLeavesTheListLeavesTheSelection() async {
        let store = makeStore(selected: ["1", "2"])
        let remaining = Array(everyStatus.dropFirst())

        await store.send(.observeDownloadsDone(remaining)) {
            $0.downloads = remaining
            $0.selection = GallerySelection(isActive: true, selectedIDs: ["2"])
        }
    }

    @MainActor
    @Test
    func aStatusChangeKeepsTheGalleryChosenAndChangesOnlyWhatApplies() async {
        let store = makeStore(selected: ["1"])
        #expect(store.state.canPauseSelection)
        #expect(!store.state.canResumeSelection)

        var changed = everyStatus
        changed[0] = sampleDownload(gid: "1", title: "Batch 1", status: .completed)
        store.exhaustivity = .off
        await store.send(.observeDownloadsDone(changed))
        await store.finish()

        #expect(store.state.selection.selectedIDs == ["1"])
        #expect(store.state.selection.isActive)
        #expect(!store.state.canPauseSelection)
        #expect(!store.state.canResumeSelection)
        #expect(store.state.canDeleteSelection)
    }

    /// The gids of `everyStatus`: 1 active, 2 paused, 3 completed, 4 queued or, in `failed`, 4 failed.
    @MainActor
    @Test(arguments: [
        SelectionAvailabilityCase(selected: [], pause: false, resume: false, delete: false),
        SelectionAvailabilityCase(selected: ["3"], pause: false, resume: false, delete: true),
        SelectionAvailabilityCase(selected: ["1"], pause: true, resume: false, delete: true),
        SelectionAvailabilityCase(selected: ["4"], pause: false, resume: true, delete: true),
        SelectionAvailabilityCase(selected: ["2"], pause: false, resume: true, delete: true),
        SelectionAvailabilityCase(selected: ["1", "2", "3"], pause: true, resume: true, delete: true)
    ])
    func eachControlAppliesOnlyToItsStatuses(testCase: SelectionAvailabilityCase) {
        let store = makeStore(selected: testCase.selected)

        #expect(store.state.canPauseSelection == testCase.pause)
        #expect(store.state.canResumeSelection == testCase.resume)
        #expect(store.state.canDeleteSelection == testCase.delete)
    }

    @MainActor
    @Test
    func aQueuedDownloadCanBePaused() {
        let queued = sampleDownload(gid: "5", title: "Queued", status: .queued)
        let store = makeStore(downloads: [queued], selected: ["5"])

        #expect(store.state.canPauseSelection)
        #expect(!store.state.canResumeSelection)
    }

    // MARK: The three controls

    @MainActor
    @Test
    func pauseKeepsTheModeAndRunsOneRequestAtATime() async {
        let calls = LockIsolated<[String]>([])
        let (release, releaser) = AsyncStream.makeStream(of: Void.self)
        let store = makeStore(selected: ["1", "2", "3"], holdingPause: release, calls: calls)

        await store.send(.pauseSelectionTapped)
        await store.receive(\.pauseDownloads) {
            $0.runningBatch = .pause
        }
        // Until the first request is through, no control starts another.
        await store.send(.pauseSelectionTapped)
        await store.send(.resumeSelectionTapped)
        await store.send(.deleteSelectionTapped)
        releaser.finish()
        await store.receive(\.pauseDownloadsDone) {
            $0.runningBatch = nil
        }

        #expect(calls.value == ["pause 1"])
        #expect(store.state.selection.selectedIDs == ["1", "2", "3"])
        #expect(store.state.selection.isActive)
    }

    @MainActor
    @Test
    func aRefusedResumeKeepsTheModeAndTheSelection() async {
        let calls = LockIsolated<[String]>([])
        let store = makeStore(selected: ["1", "2", "4"], refusing: ["2"], calls: calls)
        store.exhaustivity = .off

        await store.send(.resumeSelectionTapped)
        await store.receive(\.resumeDownloads)
        await store.receive(\.resumeDownloadsDone)
        await store.finish()

        #expect(calls.value == ["resume 2", "resume 4"])
        #expect(store.state.runningBatch == nil)
        #expect(store.state.toast != nil)
        #expect(store.state.selection.selectedIDs == ["1", "2", "4"])
        #expect(store.state.selection.isActive)
    }

    @MainActor
    @Test
    func aControlThatAppliesToNothingDoesNothing() async {
        let calls = LockIsolated<[String]>([])
        let store = makeStore(selected: ["3"], calls: calls)

        await store.send(.pauseSelectionTapped)
        await store.send(.resumeSelectionTapped)

        #expect(calls.value.isEmpty)
    }

    // MARK: Deleting

    @MainActor
    @Test
    func deleteAsksFirstAndEndsTheModeWhenEveryDeletionSucceeded() async {
        let calls = LockIsolated<[String]>([])
        let store = makeStore(selected: ["2", "3"], calls: calls)
        store.exhaustivity = .off

        await store.send(.deleteSelectionTapped)
        await store.receive(\.deleteDownloadsButtonTapped)
        #expect(store.state.confirmationDialog != nil)
        #expect(calls.value.isEmpty)
        #expect(store.state.runningBatch == nil)

        await store.send(.confirmationDialog(.presented(.confirmBatchDelete(["2", "3"]))))
        await store.receive(\.deleteDownloads)
        #expect(store.state.runningBatch == .delete)
        await store.receive(\.deleteDownloadsDone)
        await store.finish()

        #expect(calls.value == ["delete 2", "delete 3"])
        #expect(store.state.runningBatch == nil)
        #expect(store.state.selection == GallerySelection())
        // VoiceOver goes on to the gallery that followed the first one deleted.
        #expect(store.state.pendingVoiceOverFocus == .gallery("4"))
        await store.send(.clearPendingVoiceOverFocus)
        #expect(store.state.pendingVoiceOverFocus == nil)
    }

    @MainActor
    @Test
    func aDeletionThatFailedInPartKeepsTheModeAndTheFailedOnes() async {
        let calls = LockIsolated<[String]>([])
        let store = makeStore(selected: ["2", "3"], refusing: ["3"], calls: calls)
        store.exhaustivity = .off

        await store.send(.deleteDownloads(gids: ["2", "3"]))
        await store.receive(\.deleteDownloadsDone)
        await store.finish()

        #expect(store.state.selection.isActive)
        #expect(store.state.selection.selectedIDs == ["3"])
        #expect(store.state.runningBatch == nil)
        #expect(store.state.toast != nil)
        #expect(store.state.pendingVoiceOverFocus == .gallery("3"))
    }

    @MainActor
    @Test
    func deletingTheLastGalleriesSendsVoiceOverToTheOneBefore() async {
        let store = makeStore(selected: ["3", "4"], calls: LockIsolated([]))
        store.exhaustivity = .off

        await store.send(.deleteDownloads(gids: ["3", "4"]))
        await store.receive(\.deleteDownloadsDone)
        await store.finish()

        #expect(store.state.pendingVoiceOverFocus == .gallery("2"))
    }

    @MainActor
    @Test
    func deletingEverythingSendsVoiceOverToTheEmptyPage() async {
        let store = makeStore(selected: ["1", "2", "3", "4"], calls: LockIsolated([]))
        store.exhaustivity = .off

        await store.send(.deleteDownloads(gids: ["1", "2", "3", "4"]))
        await store.receive(\.deleteDownloadsDone)
        await store.finish()

        #expect(store.state.pendingVoiceOverFocus == .empty)
        #expect(!store.state.selection.isActive)
    }

    @MainActor
    @Test
    func thePageIsNotReloadedWhileSelecting() async {
        let store = makeStore(selected: ["1"])

        await store.send(.refreshDownloads)
    }
}

// MARK: - Cases

struct SelectionAvailabilityCase: Sendable {
    let selected: Set<String>
    let pause: Bool
    let resume: Bool
    let delete: Bool
}

// MARK: - Fixtures

private extension DownloadsSelectionModeTests {
    /// Active, paused, completed and failed, in the list's order.
    var everyStatus: [DownloadedGallery] {
        let statuses: [DownloadFixtureStatus] = [.downloading, .paused, .completed, .failed]
        return zip(["1", "2", "3", "4"], statuses).map({ gid, status in
            sampleDownload(gid: gid, title: "Batch \(gid)", status: status)
        })
    }

    /// A store over `everyStatus` or `downloads`. With `selected`, select mode is on. The client records each call in
    /// `calls` and refuses the gids in `refusing`.
    @MainActor
    func makeStore(
        downloads: [DownloadedGallery]? = nil,
        selected: Set<String>? = nil,
        refusing: Set<String> = [],
        holdingPause: AsyncStream<Void>? = nil,
        calls: LockIsolated<[String]> = LockIsolated([])
    ) -> TestStoreOf<DownloadsReducer> {
        var initialState = DownloadsReducer.State()
        initialState.loadingState = .idle
        initialState.downloads = downloads ?? everyStatus
        if let selected {
            initialState.selection = GallerySelection(isActive: true, selectedIDs: selected)
        }

        @Sendable func perform(_ verb: String, _ gid: String) throws {
            calls.withValue({ $0.append("\(verb) \(gid)") })
            guard !refusing.contains(gid) else { throw AppError.unknown }
        }

        return TestStore(initialState: initialState, reducer: DownloadsReducer.init) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
            $0.downloadClient = DownloadClient()
            $0.downloadClient.pause = { gid in
                // A held request returns once the test ends the stream.
                if let holdingPause {
                    for await _ in holdingPause {}
                }
                try perform("pause", gid)
            }
            $0.downloadClient.resume = { try perform("resume", $0) }
            $0.downloadClient.delete = { try perform("delete", $0) }
        }
    }
}
