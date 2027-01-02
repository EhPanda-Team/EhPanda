import AnalyticsClient
public import AppComponents
public import AppModels
public import AppTools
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
///   (``ErrorInfoView``) show the first refusal. A batch that succeeded stays silent. These and the next one are
///   ``DownloadsSelectionReducer``'s.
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
    /// An action on the chosen galleries that select mode started. One runs at a time (G-03).
    public enum SelectionBatch: Equatable, Sendable {
        case pause
        case resume
        case delete
    }

    /// Where VoiceOver goes after a deletion took galleries away (D-15).
    public enum VoiceOverFocusTarget: Equatable, Sendable {
        case gallery(String)
        case empty
    }

    public enum Dialog: Equatable, Sendable {
        case confirmBatchDelete([String])
    }
    @CasePathable
    public enum Delegate: Equatable, Sendable {
        /// Asks the app root to open a download's detail. The root knows the window's size classes,
        /// so it decides between a modal and `pushGalleryDetail` back to this host.
        case openGalleryDetail(DownloadedGallery)
        case openHeroGalleryDetail(DownloadedGallery, heroOrigin: GalleryHeroID)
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
        /// The chosen galleries. On iPhone and iPad they are those of select mode. The macOS grid, where selection is
        /// always on, leaves the mode off.
        public var selection = GallerySelection()
        /// The action select mode started and has not finished.
        public var runningBatch: SelectionBatch?
        /// The listed galleries when a deletion started in select mode; VoiceOver's next place is found among them.
        public var listedBeforeDeletion = [String]()
        public var pendingVoiceOverFocus: VoiceOverFocusTarget?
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

        /// The opening of a local gallery the reader is still waiting for, if one is.
        public var readingRequestID: UUID?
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
        case galleryHeroTapped(String, heroOrigin: GalleryHeroID)
        case pushGalleryDetail(DownloadedGallery)
        case pushHeroGalleryDetail(DownloadedGallery, heroOrigin: GalleryHeroID)
        case path(StackActionOf<GalleryPath>)
        case favorites(GalleryFavoritesReducer.Action)
        case destination(PresentationAction<Destination.Action>)
        case confirmationDialog(PresentationAction<Dialog>)
        case inspectorButtonTapped(String)
        case folderManagerButtonTapped
        case toast(PresentationAction<Never>)
        case presentErrorInfo(ErrorInfo)
        case rows(IdentifiedActionOf<DownloadRowReducer>)

        case selectTapped
        case selectGalleryTapped(gid: String)
        case endSelection
        case toggleSelection(gid: String)
        case toggleSelectAll
        case pauseSelectionTapped
        case resumeSelectionTapped
        case deleteSelectionTapped
        case clearPendingVoiceOverFocus

        // The macOS grid's clicks, marquee and `⌘A`.
        case selectGallery(gid: String, modifier: MacGridSelectionModifier)
        case selectAllVisible
        case updateMarqueeSelection(
            intersectingGIDs: Set<String>,
            baseSelection: Set<String>,
            modifier: MacGridSelectionModifier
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
            // Another folder or another search shows other galleries, so select mode ends with the chosen ones left
            // behind (D-09, G-12). The same value again changes nothing.
            .onChange(of: \.keyword) { _, state in
                DownloadsSelectionReducer.endSelectMode(state: &state)
                return .none
            }
            .onChange(of: \.folderFilter) { _, state in
                DownloadsSelectionReducer.endSelectMode(state: &state)
                return .none
            }
        Scope(\.favorites, action: \.favorites, GalleryFavoritesReducer.init)

        Reduce { state, action in
            switch action {
            case .binding:
                return .none

            // Choosing several downloads, and every batch over them, is ``DownloadsSelectionReducer``'s.
            case .selectTapped, .selectGalleryTapped, .endSelection, .toggleSelection, .toggleSelectAll,
                 .pauseSelectionTapped, .resumeSelectionTapped, .deleteSelectionTapped, .clearPendingVoiceOverFocus,
                 .selectGallery, .selectAllVisible, .updateMarqueeSelection, .moveDownloads, .pauseDownloads,
                 .pauseDownloadsDone, .resumeDownloads, .resumeDownloadsDone, .updateDownloads, .addFavorites,
                 .deleteDownloadsButtonTapped, .confirmationDialog, .deleteDownloads, .deleteDownloadsDone:
                return .none

            case .galleryTapped(let gid):
                // Bail if the download vanished between the observation update and this tap; routing to
                // detail with `.empty` would write an unresolvable (random-gid) history entry.
                guard let download = state.downloads.first(where: { $0.gid == gid }) else { return .none }
                return .send(.delegate(.openGalleryDetail(download)))

            case .galleryHeroTapped(let gid, let heroOrigin):
                guard let download = state.downloads.first(where: { $0.gid == gid }) else { return .none }
                return .send(.delegate(.openHeroGalleryDetail(download, heroOrigin: heroOrigin)))

            case .pushGalleryDetail(let download):
                return pushGalleryDetail(download, heroOrigin: nil, state: &state)

            case .pushHeroGalleryDetail(let download, let heroOrigin):
                return pushGalleryDetail(download, heroOrigin: heroOrigin, state: &state)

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
                // No reload while selecting (G-14). Only iPhone and iPad have a select mode.
                guard !state.selection.isActive else { return .none }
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
                    DownloadsSelectionReducer.endSelectMode(state: &state)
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

        // After the list's own handling, so it reads what that left.
        DownloadsSelectionReducer()
    }

    private func pushGalleryDetail(
        _ download: DownloadedGallery,
        heroOrigin: GalleryHeroID?,
        state: inout State
    ) -> Effect<Action> {
        let screen = GalleryPath.State.gallery(.init(seededFrom: download, heroOrigin: heroOrigin))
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
