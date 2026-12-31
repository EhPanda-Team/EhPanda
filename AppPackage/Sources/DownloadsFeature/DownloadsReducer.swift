import AnalyticsClient
public import AppComponents
public import AppModels
import AppTools
public import ComposableArchitecture
public import CoreGraphics
import DownloadClient
public import Foundation
public import GalleryFeature
import HapticsClient
public import IdentifiedCollections
public import ReadingFeature
import Resources

/// The downloads list.
///
/// **Failure-reporting policy: the observed record is this screen's feedback, so a mutation failure
/// is silent unless the record cannot state it — deliberately, and enumerated (DES-3).** A refused
/// mutation leaves the row exactly as the record still describes it, and the write-through index
/// re-renders that row through `observeDownloads`, so for most of the actions below the screen has
/// already answered. Where it cannot answer that way, this reducer reports through its `toast`
/// surface, which is not a general outcome channel (DEF-15-05). The enumeration below is the
/// complete set of result-carrying actions and is meant to be checked against `Action` when one is
/// added: a new result-carrying action with no stated disposition contradicts this doc.
///
/// - `createDefaultFolderDone` — **reports** failure through a toast and error haptic. On success,
///   refresh the folder list so the new destination appears and its bootstrap action disappears.
///
/// The screen's other presentation surfaces are confirmation prompts rather than outcome channels:
/// the per-item move and delete dialogs owned by ``DownloadRowReducer``. Neither reports an outcome,
/// so the argument is unchanged by where the confirmation lives:
///
/// - `moveDownloadDone` — **deliberately silent** on failure: the row keeps its current folder, so
///   the screen already says the move did not happen.
/// - `updateDownloadDone` — **deliberately silent** on failure: the update badge stays put, which
///   is the same statement.
/// - `deleteDownloadDone` — **deliberately silent** on failure: the row is still there.
/// - `openReadingDone` — **reports by behaviour**: a failed local load falls back to the remote
///   reader, and bails without presenting only when the record itself vanished mid-flight, since
///   there is then nothing to seed a reader with.
/// - `toggleDownloadPauseDone` — **reports** (DEF-15-05): the record-says-so argument never covered
///   this one, because a refused toggle moves nothing at all, so silence was indistinguishable from
///   a dropped tap. It is the same refusal the inspector reports (WR-05), seen from this screen, and
///   the failure arm now sets `toast` through the shared `actionFailureToast` mapping. The success
///   arm stays silent: `observeDownloads` re-renders the row with its new status.
/// - `performQueueOperationDone` — **reports** failure through the same `actionFailureToast` mapping, for the
///   reason `toggleDownloadPauseDone` does: a refused queue operation (`.notFound` for a record deleted
///   underneath the row, `.unknown` for a status or queue place that no longer allows it) moves nothing on
///   screen. The success arm stays silent: `observeDownloads` re-renders the list in its new order.
/// - `pauseDownloadsDone` and `resumeDownloadsDone`: **report** the downloads a batch could not pause or
///   resume, with one persistent toast stating how many and one error haptic (D-13). Its diagnostics
///   (``ErrorInfoView``) show the first refusal. A batch that succeeded stays silent.
/// - `deleteDownloadsDone`: takes the deleted downloads out of the selection and leaves the failed ones in
///   it (D-14). It **reports** the failed ones as the two batches above do, stating how many could not be
///   deleted.
/// - `favorites` (``GalleryFavoritesReducer``): **reports** failed add, move, and remove actions through a
///   persistent action-titled diagnostic toast (opening ``ErrorInfoView``) and error haptic, because
///   `DownloadManifest` does not persist favorites state and a refused remote mutation leaves both the
///   download record and `@Shared(.favoriteMarks)` unchanged. On server confirmation it updates
///   `@Shared(.favoriteMarks)`, plays the success haptic, and forwards its delegate through ``AppReducer``
///   for ``FavoritesReducer`` cache updates.
public enum DownloadsMarqueeSelection {
    public static func normalizedRect(from start: CGPoint, to current: CGPoint) -> CGRect {
        MacGridSelection.normalizedRect(from: start, to: current)
    }

    public static func intersectingIDs(
        in rect: CGRect,
        itemFrames: [String: CGRect]
    ) -> Set<String> {
        MacGridSelection.intersectingIDs(in: rect, itemFrames: itemFrames)
    }
}

@Reducer
public struct DownloadsReducer: Sendable {
    public enum SelectionModifier: Equatable, Sendable {
        case none
        case toggle
        case range
    }

    public enum Dialog: Equatable, Sendable {
        case confirmBatchDelete([String])
    }
    @CasePathable
    public enum Delegate: Equatable, Sendable {
        /// Asks the app root to open a download's detail. The root knows the window's size classes,
        /// so it decides between a modal and `pushGalleryDetail` back to this host.
        case openGalleryDetail(DownloadedGallery)
        case openMacReader(ReadingReducer.State)
        case openLogin
    }

    @Reducer
    public enum Destination {
        case inspector(DownloadInspectorReducer)
        case reading(ReadingReducer)
        case folderManager(FolderManagerReducer)
        @ReducerCaseIgnored case errorInfo(ErrorInfo)
    }

    /// A download a batch could not act on, with the client's refusal.
    public struct BatchFailure: Equatable, Sendable {
        public let gid: String
        public let error: AppError

        public init(gid: String, error: AppError) {
            self.gid = gid
            self.error = error
        }
    }

    private enum CancelID {
        case observeDownloads
        case fetchFolders
    }

    @ObservableState
    public struct State: Equatable {
        @SharedReader(.setting) public var setting: Setting
        public var path = StackState<GalleryPath.State>()
        public var favorites = GalleryFavoritesReducer.State()
        @Presents public var destination: Destination.State?
        @Presents public var confirmationDialog: ConfirmationDialogState<Dialog>?
        @Presents public var toast: AppAlertState<Never>?
        public var keyword = ""
        public var visibleGalleryID: String?
        public var folderFilter: DownloadFolderFilter = .all
        public var folders = [String]()
        public var isCreatingDefaultFolder = false
        public var selectedGIDs = Set<String>()
        public var selectionAnchorGID: String?
        public var rows = IdentifiedArrayOf<DownloadRowReducer.State>()
        /// Only `.loading` (until the first snapshot lands) and `.idle` ever occur: the list reads
        /// the coordinator's in-memory index, which cannot fail (DEF-15-06), so the view carries no
        /// error state for it.
        public var loadingState: LoadingState = .loading
        public var hasLoadedInitialDownloads = false

        /// The observed snapshot, stored one row at a time.
        ///
        /// The rows are the storage because each carries its own delete confirmation
        /// (see ``DownloadRowReducer``); this projection keeps the snapshot the shape the rest of
        /// the reducer reads and writes it in. The setter matches incoming galleries onto existing
        /// rows by id rather than rebuilding the array, which is what lets a presented dialog
        /// survive an `observeDownloads` tick — and those tick constantly while a download runs, so
        /// rebuilding would tear the dialog down mid-decision.
        ///
        /// Ids are uniqued rather than assumed unique: a duplicate gid in a snapshot is not
        /// expected, and every lookup here already treats the first match as the row, but
        /// `uniqueElements:` would trap on one instead of resolving it the same way.
        public var downloads: [DownloadedGallery] {
            get { rows.map(\.download) }
            set {
                rows = IdentifiedArrayOf<DownloadRowReducer.State>(
                    newValue.map({ download in
                        guard var row = rows[id: download.id] else { return .init(download: download) }
                        row.download = download
                        return row
                    }),
                    uniquingIDsWith: { first, _ in first }
                )
            }
        }

        public var readingRequestID = UUID()
        public var usesMacWindowRouting: Bool

        public init(usesMacWindowRouting: Bool? = nil) {
            if let usesMacWindowRouting {
                self.usesMacWindowRouting = usesMacWindowRouting
            } else {
                #if os(macOS)
                self.usesMacWindowRouting = true
                #else
                self.usesMacWindowRouting = false
                #endif
            }
        }

        public var filteredDownloads: [DownloadedGallery] {
            downloads.filter {
                $0.matches(folderFilter: folderFilter)
                    && (
                        keyword.isEmpty
                            || $0.searchableText.caseInsensitiveContains(keyword)
                    )
            }
        }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case delegate(Delegate)
        case galleryTapped(String)
        case pushGalleryDetail(DownloadedGallery)
        case path(StackActionOf<GalleryPath>)
        case favorites(GalleryFavoritesReducer.Action)
        case destination(PresentationAction<Destination.Action>)
        case confirmationDialog(PresentationAction<Dialog>)
        case inspectorButtonTapped(String)
        case folderManagerButtonTapped
        case toast(PresentationAction<Never>)
        case presentErrorInfo(ErrorInfo)
        case rows(IdentifiedActionOf<DownloadRowReducer>)

        case selectGallery(gid: String, modifier: SelectionModifier)
        case selectAllVisible
        case clearSelection
        case updateMarqueeSelection(
            intersectingGIDs: Set<String>,
            baseSelection: Set<String>,
            modifier: SelectionModifier
        )
        case moveDownloads(gids: [String], folderName: String)
        case pauseDownloads(gids: [String])
        case pauseDownloadsDone([BatchFailure])
        case resumeDownloads(gids: [String])
        case resumeDownloadsDone([BatchFailure])
        case updateDownloads(gids: [String])
        case addFavorites(galleries: [Gallery], slot: Int)
        case deleteDownloadsButtonTapped(gids: [String])
        case deleteDownloads(gids: [String])
        case deleteDownloadsDone(deletedGIDs: [String], failures: [BatchFailure])

        case onPresented
        case fetchDownloads
        case fetchDownloadsDone([DownloadedGallery])
        case observeDownloads
        case observeDownloadsDone([DownloadedGallery])
        case refreshDownloads
        case refreshDownloadsDone
        case fetchFolders
        case fetchFoldersDone([String])
        case createDefaultFolder
        case createDefaultFolderDone(Result<[String], AppError>)
        case moveDownload(gid: String, folderName: String)
        case moveDownloadDone(Result<Void, AppError>)
        case openReading(String)
        case openReadingDone(
            requestID: UUID,
            gid: String,
            result: Result<(download: DownloadedGallery, manifest: DownloadManifest), AppError>
        )
        case toggleDownloadPause(String)
        case toggleDownloadPauseDone(Result<Void, AppError>)
        case performQueueOperation(gid: String, operation: DownloadQueueOperation)
        case performQueueOperationDone(Result<Void, AppError>)
        case updateDownload(String)
        case updateDownloadDone(Result<Void, AppError>)
        case deleteDownload(String)
        case deleteDownloadDone(Result<Void, AppError>)
    }

    @Dependency(\.analyticsClient) private var analyticsClient
    @Dependency(\.downloadClient) private var downloadClient
    @Dependency(\.hapticsClient) private var hapticsClient

    public init() {}

    public var body: some Reducer<State, Action> {
        BindingReducer()
        Scope(\.favorites, action: \.favorites, GalleryFavoritesReducer.init)

        Reduce { state, action in
            switch action {
            case .binding:
                pruneSelection(state: &state)
                return .none

            case .selectGallery(let gid, let modifier):
                let visibleIDs = state.filteredDownloads.map(\.gid)
                guard visibleIDs.contains(gid) else { return .none }
                switch modifier {
                case .none:
                    state.selectedGIDs = [gid]
                    state.selectionAnchorGID = gid
                case .toggle:
                    if state.selectedGIDs.contains(gid) {
                        state.selectedGIDs.remove(gid)
                    } else {
                        state.selectedGIDs.insert(gid)
                    }
                    state.selectionAnchorGID = gid
                case .range:
                    if let anchor = state.selectionAnchorGID,
                       let anchorIndex = visibleIDs.firstIndex(of: anchor),
                       let targetIndex = visibleIDs.firstIndex(of: gid)
                    {
                        let low = min(anchorIndex, targetIndex)
                        let high = max(anchorIndex, targetIndex)
                        state.selectedGIDs.formUnion(visibleIDs[low...high])
                    } else {
                        state.selectedGIDs = [gid]
                        state.selectionAnchorGID = gid
                    }
                }
                return .none

            case .selectAllVisible:
                let visibleIDs = state.filteredDownloads.map(\.gid)
                state.selectedGIDs = Set(visibleIDs)
                if let anchor = state.selectionAnchorGID, state.selectedGIDs.contains(anchor) {
                    return .none
                }
                state.selectionAnchorGID = visibleIDs.first
                return .none

            case .clearSelection:
                state.selectedGIDs.removeAll()
                state.selectionAnchorGID = nil
                return .none

            case .updateMarqueeSelection(let intersectingGIDs, let baseSelection, let modifier):
                let visibleSet = Set(state.filteredDownloads.map(\.gid))
                let validIntersecting = intersectingGIDs.intersection(visibleSet)
                let validBase = baseSelection.intersection(visibleSet)
                switch modifier {
                case .none:
                    state.selectedGIDs = validIntersecting
                case .toggle:
                    state.selectedGIDs = validBase.symmetricDifference(validIntersecting)
                case .range:
                    state.selectedGIDs = validBase.union(validIntersecting)
                }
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
                    gids.contains($0.gid) && ($0.displayStatus == .active || $0.displayStatus == .queued)
                }))
                guard !targets.isEmpty else { return .none }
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

            case .pauseDownloadsDone(let failures):
                guard !failures.isEmpty else { return .none }
                state.toast = .batchFailure(
                    failures, action: .pause, message: .downloadsPauseFailedCount(count: failures.count)
                )
                return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })

            case .resumeDownloads(let gids):
                let targets = state.downloads.filter({
                    gids.contains($0.gid) && ($0.displayStatus == .inactive || $0.displayStatus == .error)
                })
                guard !targets.isEmpty else { return .none }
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
                state.selectedGIDs.subtract(deletedGIDs)
                if let anchor = state.selectionAnchorGID, !state.selectedGIDs.contains(anchor) {
                    state.selectionAnchorGID = nil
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

            case .galleryTapped(let gid):
                // Bail if the download vanished between the observation update and this tap; routing to
                // detail with `.empty` would write an unresolvable (random-gid) history entry.
                guard let download = state.downloads.first(where: { $0.gid == gid }) else { return .none }
                return .send(.delegate(.openGalleryDetail(download)))

            case .pushGalleryDetail(let download):
                // Seed the detail with the locally downloaded gallery/badge so it renders offline.
                // The download is carried through the action, so there is no re-lookup by gid.
                let screen = GalleryPath.State.gallery(.init(seededFrom: download))
                // Same derivation as the other four gallery-detail entry paths, taken from the
                // download's gallery projection so all five produce an identical payload shape.
                let sourceGallery = download.gallery
                return .merge(
                    .run(operation: { _ in
                        analyticsClient.send(.galleryDetailOpened(
                            category: sourceGallery.category,
                            tagNamespaces: TagNamespaceCounts(tags: sourceGallery.tags)
                        ))
                    }),
                    GalleryNavigation.presentationEffect(
                        id: state.path.appendGuardingDuplicate(screen),
                        screen: screen,
                        embed: { .path(.element(id: $0, action: $1)) }
                    )
                )

            case .delegate:
                return .none

            case .inspectorButtonTapped(let gid):
                state.destination = .inspector(.init(gid: gid))
                // Presenting the inspector starts its inspection load and download observation,
                // replacing the sheet view's former `onAppear`.
                return .send(.destination(.presented(.inspector(.onPresented))))

            case .folderManagerButtonTapped:
                state.destination = .folderManager(.init())
                // Presenting the sheet is what loads its folders, replacing the sheet view's former
                // `onAppear` (the view is shared with GalleryFeature, which does the same).
                return .send(.destination(.presented(.folderManager(.fetchFolders))))

            // The row confirmed its own dialog; the deletion itself is a list-level effect.
            case .rows(.element(id: let gid, action: .delegate(.confirmDelete))):
                return .send(.deleteDownload(gid))

            case .rows(.element(id: let gid, action: .delegate(.move(let folder)))):
                return .send(.moveDownload(gid: gid, folderName: folder))

            case .rows:
                return .none

            case .toast:
                return .none

            // Sent by `AppReducer` when the Downloads tab becomes the visible one — the tab root's
            // replacement for its former view `onAppear`. Guarded, so re-activating a populated tab
            // only refreshes the folder list.
            case .onPresented:
                guard !state.hasLoadedInitialDownloads else { return .send(.fetchFolders) }
                state.hasLoadedInitialDownloads = true
                return .merge(
                    .send(.fetchDownloads),
                    .send(.observeDownloads),
                    .send(.fetchFolders)
                )

            case .fetchDownloads:
                state.loadingState = .loading
                return .run { send in
                    await send(.fetchDownloadsDone(await downloadClient.fetchDownloads()))
                }

            case .fetchDownloadsDone(let downloads), .observeDownloadsDone(let downloads):
                guard state.downloads != downloads || state.loadingState != .idle else {
                    return .none
                }
                // Taken before the assignment below — `state.downloads` is still the previous
                // snapshot at this point, and it is the only copy of it that exists.
                let outcomes = Self.outcomeTransitions(from: state.downloads, to: downloads)
                state.downloads = downloads
                state.loadingState = .idle
                pruneSelection(state: &state)
                guard !outcomes.isEmpty else { return .none }
                return .merge(outcomes.map({ outcome in
                    .run(operation: { _ in analyticsClient.send(.downloadStateChanged(outcome)) })
                }))

            case .observeDownloads:
                return .run { send in
                    for await downloads in downloadClient.observeDownloads() {
                        await send(.observeDownloadsDone(downloads))
                    }
                }
                .cancellable(id: CancelID.observeDownloads, cancelInFlight: true)

            case .refreshDownloads:
                return .run { send in
                    await downloadClient.refreshDownloads()
                    await send(.refreshDownloadsDone)
                }

            case .refreshDownloadsDone:
                return .send(.fetchFolders)

            case .createDefaultFolder:
                guard !state.isCreatingDefaultFolder, state.folders.isEmpty else { return .none }
                state.isCreatingDefaultFolder = true
                return .merge(
                    .cancel(id: CancelID.fetchFolders),
                    .run { send in
                        try await downloadClient.createFolder(Defaults.FilePath.defaultDownloadFolder)
                        let folders = await downloadClient.fetchFolders()
                        await send(.createDefaultFolderDone(.success(folders)))
                    } catch: { error, send in
                        await send(.createDefaultFolderDone(.failure(AppError(error))))
                    }
                )

            case .createDefaultFolderDone(let result):
                state.isCreatingDefaultFolder = false
                switch result {
                case .success(let folders):
                    state.folders = folders
                    return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.success) })
                case .failure(let error):
                    state.toast = .error(caption: error.alertText)
                    return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })
                }

            case .fetchFolders:
                guard !state.isCreatingDefaultFolder else { return .none }
                return .run { send in
                    await send(.fetchFoldersDone(await downloadClient.fetchFolders()))
                }
                .cancellable(id: CancelID.fetchFolders, cancelInFlight: true)

            case .fetchFoldersDone(let folders):
                state.folders = folders
                if case .folder(let name) = state.folderFilter,
                   !folders.contains(name) {
                    state.folderFilter = .all
                    pruneSelection(state: &state)
                }
                return .none

            case .moveDownload(let gid, let folderName):
                return .run { send in
                    try await downloadClient.moveDownload(gid, folderName)
                    await send(.moveDownloadDone(.success(())))
                } catch: { error, send in
                    await send(.moveDownloadDone(.failure(AppError(error))))
                }

            case .moveDownloadDone(let result):
                if case .success = result {
                    // Outcome only. The destination folder name is user-authored text and never
                    // crosses the boundary; the signal says a move happened, not where to.
                    return .merge(
                        .run(operation: { _ in analyticsClient.send(.downloadStateChanged(.moved)) }),
                        .send(.fetchFolders)
                    )
                }
                // Disposition (list-level policy on `DownloadsReducer`): deliberately silent. A
                // failed move is not a move, and the row still shows the folder it never left.
                return .none

            case .openReading(let gid):
                let requestID = UUID()
                state.readingRequestID = requestID
                return .run { send in
                    await send(
                        .openReadingDone(
                            requestID: requestID,
                            gid: gid,
                            result: .success(try await downloadClient.loadManifest(gid))
                        )
                    )
                } catch: { error, send in
                    await send(.openReadingDone(requestID: requestID, gid: gid, result: .failure(AppError(error))))
                }

            case .openReadingDone(let requestID, let gid, let result):
                guard state.readingRequestID == requestID else { return .none }
                var readingState: ReadingReducer.State
                if case .success(let (download, manifest)) = result {
                    readingState = .init(
                        gallery: download.gallery, contentSource: .local(download: download, manifest: manifest)
                    )
                } else {
                    // Disposition (list-level policy on `DownloadsReducer`): reports by behaviour.
                    // Local load failed; fall back to remote — but only if the download record is still
                    // around to seed the reader. If it vanished mid-flight there's nothing to open, so
                    // bail rather than push a blank (`.empty`) reader. The fallback IS the report: the
                    // user asked to read and gets a reader, from the only source left.
                    guard let download = state.downloads.first(where: { $0.gid == gid }) else { return .none }
                    readingState = .init(gallery: download.gallery, contentSource: .remote)
                    // A downloaded gallery has no persisted detail, so fall back to a language-agnostic
                    // Live Text hint rather than leaving it unset.
                    readingState.language = .other
                }
                if state.usesMacWindowRouting {
                    return .send(.delegate(.openMacReader(readingState)))
                }
                state.destination = .reading(readingState)
                return .send(.destination(.presented(.reading(.onPresented))))

            case .toggleDownloadPause(let gid):
                // Direction is read here, at request time, because the `Done` action carries no gid
                // and the snapshot may have moved on by then. `.active` is being paused,
                // `.inactive` resumed; any other status is not a user-meaningful toggle and stays
                // silent rather than guessing a direction (D-20).
                let pauseOutcome: DownloadOutcome? = switch
                    state.downloads.first(where: { $0.id == gid })?.displayStatus {
                case .active: .paused
                case .inactive: .resumed
                default: nil
                }
                return .run { send in
                    try await downloadClient.togglePause(gid)
                    if let pauseOutcome {
                        analyticsClient.send(.downloadStateChanged(pauseOutcome))
                    }
                    await send(.toggleDownloadPauseDone(.success(())))
                } catch: { error, send in
                    await send(.toggleDownloadPauseDone(.failure(AppError(error))))
                }

            case .toggleDownloadPauseDone(let result):
                // Disposition (list-level policy on `DownloadsReducer`): reports on failure
                // (DEF-15-05). This is the inspector's WR-05 refusal seen from the list —
                // `.notFound` for a record deleted underneath the row, `.unknown` for a status that
                // left the toggleable set between the render and the tap — and neither moves
                // anything on screen, so without a toast the tap is indistinguishable from one that
                // never registered. No reload accompanies it, unlike the inspector's: the rows ARE
                // the live `observeDownloads` stream, so both refusal arms are already reflected
                // there. The success arm is silent for that same reason.
                if case .failure(let error) = result {
                    state.toast = error.actionFailureToast
                }
                return .none

            case .performQueueOperation(let gid, let operation):
                return .run { send in
                    try await downloadClient.performQueueOperation(gid, operation)
                    await send(.performQueueOperationDone(.success(())))
                } catch: { error, send in
                    await send(.performQueueOperationDone(.failure(AppError(error))))
                }

            case .performQueueOperationDone(let result):
                // Disposition (list-level policy on `DownloadsReducer`): reports on failure, as
                // `toggleDownloadPauseDone` does: a refused queue operation moves nothing on screen. The
                // success arm is silent: `observeDownloads` re-renders the list in its new order.
                if case .failure(let error) = result {
                    state.toast = error.actionFailureToast
                }
                return .none

            case .updateDownload(let gid):
                return .run { send in
                    try await downloadClient.retry(gid, .update)
                    await send(.updateDownloadDone(.success(())))
                } catch: { error, send in
                    await send(.updateDownloadDone(.failure(AppError(error))))
                }

            // The DES-3 write-through index is what keeps the silence honest: failures leave the
            // current observed state in place, and the download client performs any targeted
            // surprise repair. The policy this serves is stated once, on `DownloadsReducer`.
            case .updateDownloadDone(let result):
                // `.updated`, not `.retried` or `.completed`: an update is its own queue-time
                // outcome (D-21), and the detail screen's update path reports the same name.
                // Disposition: deliberately silent on failure — a failed update is not an update,
                // and the update badge the user tapped is still there to say so.
                guard case .success = result else { return .none }
                return .run(operation: { _ in analyticsClient.send(.downloadStateChanged(.updated)) })

            case .deleteDownload(let gid):
                return .run { send in
                    try await downloadClient.delete(gid)
                    await send(.deleteDownloadDone(.success(())))
                } catch: { error, send in
                    await send(.deleteDownloadDone(.failure(AppError(error))))
                }

            case .deleteDownloadDone(let result):
                // A delete from the detail screen is a different user path in another module and
                // emits on its own completion action, so neither site double-counts the other.
                // Disposition: deliberately silent on failure — the row the user tried to delete is
                // still on screen, which is the outcome.
                guard case .success = result else { return .none }
                return .run(operation: { _ in analyticsClient.send(.downloadStateChanged(.deleted)) })

            case let .path(.element(id: _, action: .gallery(.destination(.presented(.folderManager(action)))))):
                switch action {
                case .createFolderDone, .renameFolderDone, .deleteFolderDone:
                    return .send(.fetchFolders)
                default:
                    return .none
                }

            // A vote's answer goes to the detail's own copy of the comment, with no fetch of the whole detail.
            case let .path(.element(id: _, action: .comments(.delegate(.commentVoted(gid, commentID, score, vote))))):
                guard let id = state.path.galleryID(forGID: gid) else { return .none }
                return .send(.path(.element(id: id, action: .gallery(
                    .applyCommentVote(commentID: commentID, score: score, vote: vote)
                ))))

            case let .path(.element(id: _, action: .comments(.delegate(.performedCommentAction(gid))))):
                guard let id = state.path.galleryID(forGID: gid) else { return .none }
                return .send(.path(.element(id: id, action: .gallery(.fetchGalleryDetail))))

            case let .path(.element(id: _, action: elementAction)):
                if let readingState = GalleryNavigation.macReaderState(for: elementAction) {
                    return .send(.delegate(.openMacReader(readingState)))
                }
                if GalleryNavigation.requestsLogin(for: elementAction) {
                    return .send(.delegate(.openLogin))
                }
                guard let next = GalleryNavigation.nextScreen(for: elementAction) else { return .none }
                return GalleryNavigation.presentationEffect(
                    id: state.path.appendGuardingDuplicate(next),
                    screen: next,
                    embed: { .path(.element(id: $0, action: $1)) }
                )

            case .path:
                return .none

            case .favorites:
                return .none

            case .destination(.presented(.reading(.onPerformDismiss))):
                return .send(.destination(.dismiss))

            case .destination(.presented(.folderManager(.createFolderDone))),
                 .destination(.presented(.folderManager(.renameFolderDone))),
                 .destination(.presented(.folderManager(.deleteFolderDone))):
                return .send(.fetchFolders)

            case .presentErrorInfo(let errorInfo):
                state.destination = .errorInfo(errorInfo)
                return .none

            case .destination:
                return .none
            }
        }
        .ifLet(\.$destination, action: \.destination)
        .ifLet(\.$confirmationDialog, action: \.confirmationDialog)
        .ifLet(\.$toast, action: \.toast)
        .forEach(\.rows, action: \.rows, element: DownloadRowReducer.init)
        .forEach(\.path, action: \.path)
    }

    /// The order a batch takes its downloads in: the queued ones first and the active one last. The next queued
    /// download starts as soon as the active one is paused or deleted, and no selected one may start on the way
    /// (D-12).
    private static func batchOrder(_ downloads: [DownloadedGallery]) -> [DownloadedGallery] {
        downloads.filter({ $0.displayStatus == .queued })
            + downloads.filter({ $0.displayStatus != .queued && $0.displayStatus != .active })
            + downloads.filter({ $0.displayStatus == .active })
    }

    private func pruneSelection(state: inout State) {
        let visibleSet = Set(state.filteredDownloads.map(\.gid))
        state.selectedGIDs.formIntersection(visibleSet)
        if let anchor = state.selectionAnchorGID, !visibleSet.contains(anchor) {
            state.selectionAnchorGID = nil
        }
    }
}

extension DownloadsReducer.Destination.State: Equatable {}

// MARK: Outcome transitions

extension DownloadsReducer {
    /// The outcome signals implied by moving from one downloads snapshot to the next.
    ///
    /// The observation stream delivers **full snapshots**, not events, so the obvious instrumentation
    /// — emit whenever a download reads as completed — reports one finished download again on every
    /// tick, hundreds of times. Only the *edge* is a real event, so a status is compared against the
    /// same gallery's previous status and emits only when it changed into a terminal one.
    ///
    /// Galleries absent from `previous` are excluded rather than treated as fresh transitions. On the
    /// first observation after launch the previous snapshot is empty, so without that exclusion every
    /// already-finished download in the library would look like a completion that just happened — a
    /// phantom burst on every cold start, proportional to how much the user has downloaded.
    ///
    /// A pure function of its two arguments: no state, no dependencies, so the edge semantics are
    /// unit-testable directly rather than only through a store.
    static func outcomeTransitions(
        from previous: [DownloadedGallery],
        to incoming: [DownloadedGallery]
    ) -> [DownloadOutcome] {
        let previousStatuses = Dictionary(
            previous.map({ ($0.id, $0.displayStatus) }),
            uniquingKeysWith: { first, _ in first }
        )

        // Driven by `incoming`'s order so the emitted sequence is deterministic when several
        // galleries transition in one snapshot.
        return incoming.compactMap({ download in
            // Absent from the previous snapshot: no edge was observed, so nothing is emitted.
            guard let previousStatus = previousStatuses[download.id] else { return nil }
            guard previousStatus != download.displayStatus else { return nil }

            switch download.displayStatus {
            case .completed:
                return .completed
            case .error:
                return .failed
            // Every other status change is an intermediate step, not an outcome. `.deleted` and
            // `.moved` are owned by their explicit actions, and a gallery leaving the snapshot is
            // deletion — observed there, not inferred here.
            case .active, .queued, .updateAvailable, .inactive:
                return nil
            }
        })
    }
}
