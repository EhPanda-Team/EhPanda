import AnalyticsClient
import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import DownloadClient
import GalleryFeature
import HapticsClient
import Resources

/// Choosing several downloads and acting on all of them: select mode on iPhone and iPad, the always-on selection of
/// the macOS grid, and the batches over either.
///
/// It is the other half of ``DownloadsReducer``, on the same state and actions. It runs after the list's own reducer,
/// so it reads the list as the action left it.
struct DownloadsSelectionReducer: Reducer {
    typealias State = DownloadsReducer.State
    typealias Action = DownloadsReducer.Action
    private typealias BatchFailure = DownloadsReducer.BatchFailure

    @Dependency(\.analyticsClient) private var analyticsClient
    @Dependency(\.downloadClient) private var downloadClient
    @Dependency(\.hapticsClient) private var hapticsClient

    var body: some Reducer<State, Action> {
        Reduce { state, action in
            switch action {
            // The list changed or another part of it shows: what is no longer listed leaves the selection.
            case .binding, .fetchDownloadsDone, .observeDownloadsDone, .fetchFoldersDone:
                state.selection.prune(loadedIDs: state.filteredDownloads.map(\.gid))
                return .none

            case .selectTapped:
                // There is nothing to select on a page without galleries (D-05).
                guard !state.filteredDownloads.isEmpty else { return .none }
                // A local gallery still being opened must not come up over the selection.
                state.readingRequestID = nil
                state.selection.begin()
                return .none

            // A gallery's own Select starts select mode with that gallery chosen.
            case .selectGalleryTapped(let gid):
                let visibleIDs = state.filteredDownloads.map(\.gid)
                guard !state.selection.isActive, visibleIDs.contains(gid) else { return .none }
                state.readingRequestID = nil
                state.selection.begin()
                state.selection.toggle(id: gid, visibleIDs: visibleIDs)
                return .none

            case .endSelection:
                state.selection.end()
                return .none

            case .toggleSelection(let gid):
                guard state.selection.isActive else { return .none }
                state.selection.toggle(id: gid, visibleIDs: state.filteredDownloads.map(\.gid))
                return .none

            case .toggleSelectAll:
                guard state.selection.isActive else { return .none }
                state.selection.toggleAll(visibleIDs: state.filteredDownloads.map(\.gid))
                return .none

            case .pauseSelectionTapped:
                guard state.selection.isActive, state.runningBatch == nil, state.canPauseSelection else { return .none }
                return .send(.pauseDownloads(gids: state.selectedDownloads.map(\.gid)))

            case .resumeSelectionTapped:
                guard state.selection.isActive, state.runningBatch == nil, state.canResumeSelection else {
                    return .none
                }
                return .send(.resumeDownloads(gids: state.selectedDownloads.map(\.gid)))

            case .deleteSelectionTapped:
                guard state.selection.isActive, state.runningBatch == nil, state.canDeleteSelection else {
                    return .none
                }
                return .send(.deleteDownloadsButtonTapped(gids: state.selectedDownloads.map(\.gid)))

            case .clearPendingVoiceOverFocus:
                state.pendingVoiceOverFocus = nil
                return .none

            case .selectGallery(let gid, let modifier):
                let result = MacGridSelection.applyClick(
                    id: gid,
                    visibleIDs: state.filteredDownloads.map(\.gid),
                    currentSelection: state.selection.selectedIDs,
                    anchorID: state.selection.anchorID,
                    modifier: modifier
                )
                state.selection.selectedIDs = result.selectedIDs
                state.selection.anchorID = result.anchorID
                return .none

            case .selectAllVisible:
                state.selection.selectAll(visibleIDs: state.filteredDownloads.map(\.gid))
                return .none

            case .updateMarqueeSelection(let intersectingGIDs, let baseSelection, let modifier):
                state.selection.selectedIDs = MacGridSelection.applyMarquee(
                    intersectingIDs: intersectingGIDs,
                    baseSelection: baseSelection,
                    visibleIDs: state.filteredDownloads.map(\.gid),
                    modifier: modifier
                )
                return .none

            case .moveDownloads(let gids, let folderName):
                let targetGIDs = state.downloads
                    .filter({ gids.contains($0.gid) && $0.displayStatus != .active && $0.folderName != folderName })
                    .map(\.gid)
                guard !targetGIDs.isEmpty else { return .none }
                return .merge(targetGIDs.map({ gid in
                    .send(.moveDownload(gid: gid, folderName: folderName))
                }))

            case .pauseDownloads(let gids):
                let targets = Self.batchOrder(state.downloads.filter({
                    gids.contains($0.gid) && $0.takesBatchPause
                }))
                guard !targets.isEmpty else { return .none }
                if state.selection.isActive {
                    state.runningBatch = .pause
                }
                return .run { send in
                    var failures = [BatchFailure]()
                    for download in targets {
                        do {
                            try await downloadClient.pause(download.gid)
                            // As the single pause: the active download is reported, a queued one is not.
                            if download.displayStatus == .active {
                                analyticsClient.send(.downloadStateChanged(.paused))
                            }
                        } catch {
                            failures.append(.init(gid: download.gid, error: AppError(error)))
                        }
                    }
                    await send(.pauseDownloadsDone(failures))
                }

            // Pause and Resume keep select mode and the chosen galleries (G-02), after a refusal too (D-13).
            case .pauseDownloadsDone(let failures):
                state.runningBatch = nil
                guard !failures.isEmpty else { return .none }
                state.toast = .batchFailure(
                    failures, action: .pause, message: .downloadsPauseFailedCount(count: failures.count)
                )
                return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })

            case .resumeDownloads(let gids):
                let targets = state.downloads.filter({ gids.contains($0.gid) && $0.takesBatchResume })
                guard !targets.isEmpty else { return .none }
                if state.selection.isActive {
                    state.runningBatch = .resume
                }
                return .run { send in
                    var failures = [BatchFailure]()
                    for download in targets {
                        do {
                            try await downloadClient.resume(download.gid)
                            // Resuming a failed download is a retry, under the name the detail screen reports.
                            analyticsClient.send(.downloadStateChanged(
                                download.displayStatus == .error ? .retried : .resumed
                            ))
                        } catch {
                            failures.append(.init(gid: download.gid, error: AppError(error)))
                        }
                    }
                    await send(.resumeDownloadsDone(failures))
                }

            case .resumeDownloadsDone(let failures):
                state.runningBatch = nil
                guard !failures.isEmpty else { return .none }
                state.toast = .batchFailure(
                    failures, action: .resume, message: .downloadsResumeFailedCount(count: failures.count)
                )
                return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })

            case .updateDownloads(let gids):
                let targetGIDs = state.downloads
                    .filter({ gids.contains($0.gid) && $0.canTriggerUpdate })
                    .map(\.gid)
                guard !targetGIDs.isEmpty else { return .none }
                return .merge(targetGIDs.map({ gid in
                    .send(.updateDownload(gid))
                }))

            case .addFavorites(let galleries, let slot):
                guard !galleries.isEmpty else { return .none }
                return .merge(galleries.map({ gallery in
                    .send(.favorites(.add(gallery, slot: slot)))
                }))

            case .deleteDownloadsButtonTapped(let gids):
                let targets = state.downloads.filter({ gids.contains($0.gid) })
                guard !targets.isEmpty else { return .none }
                let targetGIDs = targets.map(\.gid)
                let count = targets.count
                // A paused download is not running, so deleting it cancels nothing.
                let cancelsADownload = targets.contains(where: {
                    $0.displayStatus == .active || $0.displayStatus == .queued
                })
                state.confirmationDialog = ConfirmationDialogState(titleVisibility: .visible) {
                    TextState(localized: .deleteDownloadsCount(count: count))
                } actions: {
                    ButtonState(role: .destructive, action: .confirmBatchDelete(targetGIDs)) {
                        TextState(localized: .downloadsDeleteConfirmationAction(count: count))
                    }
                } message: {
                    TextState(
                        localized: cancelsADownload
                            ? .downloadsDeleteConfirmationMessageActive(count: count)
                            : .downloadsDeleteConfirmationMessageInactive(count: count)
                    )
                }
                return .none

            case .confirmationDialog(.presented(.confirmBatchDelete(let gids))):
                return .send(.deleteDownloads(gids: gids))

            case .confirmationDialog:
                return .none

            case .deleteDownloads(let gids):
                // The statuses are read now, not when the dialog opened.
                let targetGIDs = Self.batchOrder(state.downloads.filter({ gids.contains($0.gid) })).map(\.gid)
                guard !targetGIDs.isEmpty else { return .none }
                if state.selection.isActive {
                    state.runningBatch = .delete
                    state.listedBeforeDeletion = state.filteredDownloads.map(\.gid)
                }
                return .run { send in
                    var deletedGIDs = [String]()
                    var failures = [BatchFailure]()
                    for gid in targetGIDs {
                        do {
                            try await downloadClient.delete(gid)
                            deletedGIDs.append(gid)
                        } catch {
                            failures.append(.init(gid: gid, error: AppError(error)))
                        }
                    }
                    await send(.deleteDownloadsDone(deletedGIDs: deletedGIDs, failures: failures))
                }

            case .deleteDownloadsDone(let deletedGIDs, let failures):
                state.selection.selectedIDs.subtract(deletedGIDs)
                if let anchor = state.selection.anchorID, !state.selection.selectedIDs.contains(anchor) {
                    state.selection.anchorID = nil
                }
                if state.runningBatch == .delete {
                    state.runningBatch = nil
                    Self.finishSelectionDeletion(
                        deletedGIDs: deletedGIDs, succeededForAll: failures.isEmpty, state: &state
                    )
                }
                let analytics = Effect<Action>.run { _ in
                    for _ in deletedGIDs {
                        analyticsClient.send(.downloadStateChanged(.deleted))
                    }
                }
                guard !failures.isEmpty else { return analytics }
                state.toast = .batchFailure(
                    failures,
                    action: .RLocalizable.delete,
                    message: .downloadsDeletePartialFailed(count: failures.count)
                )
                return .merge(
                    analytics,
                    .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })
                )

            default:
                return .none
            }
        }
    }

    /// Leaves select mode, and with it a confirmation asked from it. Without the mode, the selection is left alone.
    static func endSelectMode(state: inout State) {
        guard state.selection.isActive else { return }
        state.selection.end()
        state.confirmationDialog = nil
    }

    /// The order a batch takes its downloads in: the queued ones first and the active one last. The next queued
    /// download starts as soon as the active one is paused or deleted, and no selected one may start on the way
    /// (D-12).
    private static func batchOrder(_ downloads: [DownloadedGallery]) -> [DownloadedGallery] {
        downloads.filter({ $0.displayStatus == .queued })
            + downloads.filter({ $0.displayStatus != .queued && $0.displayStatus != .active })
            + downloads.filter({ $0.displayStatus == .active })
    }

    /// A deletion from select mode ends the mode once it succeeded for every chosen gallery, else the failed ones stay
    /// chosen (G-02, D-14). VoiceOver goes on to the next remaining gallery, or to the empty page (D-15).
    private static func finishSelectionDeletion(
        deletedGIDs: [String], succeededForAll: Bool, state: inout State
    ) {
        if succeededForAll {
            endSelectMode(state: &state)
        }
        let listed = state.listedBeforeDeletion
        state.listedBeforeDeletion = []
        let deleted = Set(deletedGIDs)
        guard let firstRemovedIndex = listed.firstIndex(where: deleted.contains) else { return }
        // The observation may not have dropped the deleted rows yet.
        let remaining = state.filteredDownloads.map(\.gid).filter({ !deleted.contains($0) })
        let present = Set(remaining)
        let next = listed.dropFirst(firstRemovedIndex).first(where: present.contains)
            ?? listed.prefix(firstRemovedIndex).last(where: present.contains)
            ?? remaining.first
        state.pendingVoiceOverFocus = next.map({ .gallery($0) }) ?? .empty
    }
}

extension DownloadsReducer.State {
    /// The chosen downloads, in the list's order.
    var selectedDownloads: [DownloadedGallery] {
        filteredDownloads.filter({ selection.selectedIDs.contains($0.gid) })
    }
    /// Whether Pause, Resume and Delete apply to anything chosen (D-12).
    var canPauseSelection: Bool {
        selectedDownloads.contains(where: \.takesBatchPause)
    }
    var canResumeSelection: Bool {
        selectedDownloads.contains(where: \.takesBatchResume)
    }
    var canDeleteSelection: Bool {
        !selectedDownloads.isEmpty
    }
}

private extension DownloadedGallery {
    /// Whether a batch Pause acts on this download (D-12).
    var takesBatchPause: Bool {
        displayStatus == .active || displayStatus == .queued
    }

    /// Whether a batch Resume acts on this download: a paused or a failed one (D-12).
    var takesBatchResume: Bool {
        displayStatus == .inactive || displayStatus == .error
    }
}
