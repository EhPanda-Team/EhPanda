import AnalyticsClient
public import AppComponents
import AppLaunchAutomationClient
public import AppModels
public import AppTools
import ClipboardClient
public import ComposableArchitecture
import CookieClient
import DownloadClient
import FavoritesClient
public import Foundation
import GalleryClient
import HapticsClient
public import MyTagEditor
import MyTagsClient
public import NetworkingFeature
public import ReadingFeature
public import SwiftUI

@Reducer
public struct GalleryReducer: Sendable {
    // The gallery sub-screens are now standalone elements on the host's navigation stack. Detail asks
    // the host to push them via these delegate actions instead of owning nested child state itself.
    @CasePathable
    public enum Delegate: Equatable, Sendable {
        case pushGallery(gallery: Gallery, deepLink: GalleryDeepLink?)
        case pushPreviews(gallery: Gallery, previewConfig: PreviewConfig, language: Language?)
        case pushComments(
            gid: String, token: String, apiKey: String,
            galleryURL: URL, comments: [GalleryComment], scrollCommentID: String?
        )
        case pushGallerySearch(String)
        case pushGalleryInfo(gallery: Gallery, galleryDetail: GalleryDetail)
        case openMacReader(ReadingReducer.State)
        case openLogin
    }

    @Reducer
    public enum Destination {
        case reading(ReadingReducer)
        case archives(ArchivesReducer)
        case torrents(TorrentsReducer)
        case folderManager(FolderManagerReducer)
        @ReducerCaseIgnored case share(URL)
        @ReducerCaseIgnored case newDawn(Greeting)
        @ReducerCaseIgnored case tagDetail(TagDetail)
        /// EhPanda's Report form, opened from a comment's Report in the strip (18.1 D-01).
        case reportForm(ReportFormReducer)
        /// Add Tag, opened from a tag's Add to My Tags (design approved 2026-11-22).
        case myTagEditor(MyTagEditorReducer)
        @ReducerCaseIgnored case errorInfo(ErrorInfo)
        @ReducerCaseIgnored case favoriteCategoryPicker(FavoriteCategoryPickerSheet.SelectionBehavior)
    }

    public enum Alert: Equatable, Sendable {
        case confirmDeleteDownload
        case confirmRetryDownload(DownloadStartMode)
    }

    public enum CancelID: Hashable, Sendable {
        case fetchGalleryDetail(String)
        case fetchVersionMetadata(String)
        case fetchDownloadBadge(String)
        case fetchDownloadFolders(String)
        case observeDownload(String)
        case loadLocalPreviewURLs(String)
        case rateGallery(String)
        case favoriteMutation(String)
        case voteTag(String)
        case voteComment(String)
        case myTags(String)
    }

    @ObservableState
    public struct State: Equatable {
        @SharedReader(.tagTranslator) public var tagTranslator: TagTranslator
        // Shared, not read-only: Remove from My Tags writes the account's cached My Tags.
        @Shared(.user) public var user: User
        @Shared(.favoriteMarks) public var favoriteMarks: [String: FavoriteMark]
        @SharedReader(.setting) public var setting: Setting
        @Presents public var destination: Destination.State?
        @Presents public var inspector: GalleryInspector.State?
        @Presents public var alert: AppAlertState<Alert>?
        @Presents public var toast: AppAlertState<Never>?
        public var lastInspectorKind: GalleryInspectorKind = .comments
        public var usesTrailingInspector: Bool
        public var usesMacWindowRouting: Bool
        var pendingRequestedPage: Int?
        var wantsInspectorFromBinding = false
        var hasUserCollapsedInspector = false
        public var isInspectorPresented: Bool {
            get { inspector != nil }
            set {
                if !newValue {
                    inspector = nil
                    wantsInspectorFromBinding = false
                    hasUserCollapsedInspector = true
                } else if inspector == nil {
                    wantsInspectorFromBinding = true
                    hasUserCollapsedInspector = false
                }
            }
        }
        public var moderation: CommentModerationReducer.State
        public var showsUserRating = false
        public var showsFullTitle = false
        public var userRating = 0
        public var apiKey = ""
        public var gid: String
        public var loadingState: LoadingState = .idle
        public var gallery: Gallery
        public var galleryDetail: GalleryDetail?
        public var galleryVersionMetadata: DownloadVersionMetadata?
        public var galleryTags = [GalleryTag]()
        public var galleryPreviewURLs = [Int: URL]()
        public var localPreviewURLs = [Int: URL]()
        public var galleryComments = [GalleryComment]()
        public var previewConfig: PreviewConfig = .normal(rows: 4)
        public var downloadBadge: DownloadBadge?
        public var downloadFailureCode: DownloadFailureCode?
        /// The RECORD's own honesty — `DownloadedGallery.isIncomplete` — carried beside the failure
        /// code it is always read with.
        ///
        /// Kept apart from `downloadBadge` because since D-SSOT-10 the badge's numerator is a
        /// DISPLAY quantity: while a run's measurement stands it counts that run's credited pages,
        /// not the record's. `downloadNeedsRepair` asks whether the record still claims every page,
        /// which is a question only the record can answer, so it reads this instead of subtracting
        /// two badge numbers. Written by `applyDownload` alongside `downloadFailureCode`, so the two
        /// conjuncts always describe the same observation.
        public var downloadIsIncomplete = false
        public var downloadFolders = [String]()
        public var isFavoriteActionInFlight = false
        public var isPreparingDownload = false
        public var hasLoadedDownloadBadge = false
        public var macOpenDownloadMenuRequestID = 0
        public var macOpenFavoriteMenuRequestID = 0
        /// The page the reader resumes at (the browsing history's saved page, 0 when the gallery was never read),
        /// shown on the Read button. Refreshed when the screen is presented and when the reader closes.
        public var readingProgress = 0

        var cancellationGalleryID: String {
            gid.isEmpty ? gallery.id : gid
        }

        /// D-G5D-01: whether the header's error button offers the non-destructive `.repair` instead
        /// of the destructive `.redownload`, decided on the record's own HONESTY.
        ///
        /// A record that says it is incomplete beside a file-shaped failure has landed pages worth
        /// keeping, and a repair fetches exactly the absent ones — destroying that work to start over
        /// was never an acceptable default. The conjunct used to demand a ZERO completed count, which
        /// could only hold after a repair run's blanking loop had already emptied the record: never at
        /// the moment a user faces this button, so a mid-run file failure with 26 of 36 pages on disk
        /// was routed to the wipe as its only option. Zero-completed records satisfy the widened
        /// conjunct trivially, so nothing that used to offer the repair stopped offering it.
        ///
        /// A COMPLETE-claiming record keeps `.redownload` deliberately, and this is the boundary
        /// between Detail's two affordances rather than an omission. What can still arrive here
        /// claiming every page is exactly two families now: the wholesale-unverifiable one, where
        /// the validate-time reconciliation refused to blank anything and the manifest still claims
        /// its pages, and the operation-level one, where a pass could not produce trustworthy
        /// evidence for every claimed page and left its session-scoped signal standing over an
        /// otherwise complete record. A presence-based repair finds nothing absent to fetch and
        /// fixes neither, so the surgical route for both is the downloads inspector's widened retry
        /// (D-SSOT-08, which superseded D-G5C-01's union basis with the full page set), which
        /// carries its page selection explicitly and therefore does not depend on the record's
        /// claims; the wipe stays as the whole-gallery answer.
        ///
        /// Present-but-mismatched bytes used to be a third member of that family and are not one
        /// any more: they are now reconciled durably at validate time (D-SSOT-01), so such a gallery
        /// reads honestly incomplete, derives `.inactive`, and never faces this button at all. The
        /// PREDICATE is unchanged by that — the boundary it draws is still the record's own honesty
        /// — but the reason a complete-claiming record is offered the wipe no longer rests on a
        /// shape that can no longer reach it.
        ///
        /// **Why the incompleteness conjunct is not read off the badge (D-SSOT-10).** It used to be
        /// `badge.progress.completedPageCount < badge.progress.pageCount`. Since the badge's
        /// numerator became a DISPLAY quantity — the live run's credited page count while one stands
        /// — that expression asks "has this run finished its work", which is a different question
        /// from "does the record still claim every page" and answers it differently for exactly the
        /// wholesale-refusal family this boundary exists to route. The two readings coexist only in
        /// narrow interleavings, so the button would have flipped intermittently rather than
        /// reliably; reading `downloadIsIncomplete`, which is the record's own `isIncomplete`, makes
        /// the predicate independent of the display basis by construction instead.
        public var downloadNeedsRepair: Bool {
            guard let badge = downloadBadge, badge.status == .error else { return false }
            return downloadIsIncomplete && downloadFailureCode == .fileOperationFailed
        }
        public var didRunLaunchAutomation = false
        public var shouldCheckForRemoteUpdates = false
        public var didRequestVersionMetadata = false
        public var localPreviewRequestID = UUID()
        // A deep-link intent to act on once this detail finishes loading (see GalleryDeepLink).
        public var pendingDeepLink: GalleryDeepLink?
        public var heroOrigin: GalleryHeroID?

        // Seeded from the pushing context (a tapped list item or a freshly-fetched gallery) so the
        // detail header renders immediately and `fetchGalleryDetail` has a `galleryURL`. Gallery data
        // lives only here and dies when the screen pops. This is the only initializer, so a Detail
        // always holds a real `Gallery` — there is no empty-gallery construction path.
        public init(
            gallery: Gallery,
            pendingDeepLink: GalleryDeepLink? = nil,
            heroOrigin: GalleryHeroID? = nil,
            usesTrailingInspector: Bool = GalleryReducer.defaultUsesTrailingInspector,
            usesMacWindowRouting: Bool? = nil
        ) {
            let overlaid = gallery.applying(
                favoriteMarks: _favoriteMarks.wrappedValue,
                user: _user.wrappedValue
            )
            self.gid = overlaid.id
            self.gallery = overlaid
            self.pendingDeepLink = pendingDeepLink
            self.heroOrigin = heroOrigin
            self.usesTrailingInspector = usesTrailingInspector
            if let usesMacWindowRouting {
                self.usesMacWindowRouting = usesMacWindowRouting
            } else {
                #if os(macOS)
                self.usesMacWindowRouting = true
                #else
                self.usesMacWindowRouting = false
                #endif
            }
            moderation = CommentModerationReducer.State(galleryURL: overlaid.galleryURL)
            if usesTrailingInspector, let galleryURL = overlaid.galleryURL {
                inspector = .comments(.init(
                    gid: overlaid.id,
                    token: overlaid.token,
                    apiKey: "",
                    galleryURL: galleryURL,
                    comments: [],
                    scrollCommentID: nil
                ))
            }
        }

        mutating func updateRating(_ rating: Int) {
            userRating = min(max(rating, 1), 10)
        }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case delegate(Delegate)
        case destination(PresentationAction<Destination.Action>)
        case inspector(PresentationAction<GalleryInspector.Action>)
        case toggleInspector
        case dismissInspector
        case galleryInfoButtonTapped
        case previewsButtonTapped
        case commentsButtonTapped(scrollCommentID: String? = nil)
        case presentReading
        case archivesButtonTapped
        case torrentsButtonTapped
        case folderManagerButtonTapped
        case shareButtonTapped(URL)
        case presentNewDawn(Greeting)
        case tagDetailButtonTapped(TagDetail)
        case tagSearchTapped(keyword: String, namespace: TagNamespace?)
        case alert(PresentationAction<Alert>)
        case deleteDownloadButtonTapped
        case retryDownloadButtonTapped(DownloadStartMode)
        case onPresented
        case didLoginChanged(Bool)
        case toggleShowFullTitle
        case toggleShowUserRating
        case copyText(String)
        case updateRating(Int)
        case confirmRating(Int)
        case confirmRatingDone
        case syncGreeting(Greeting)
        case saveGalleryHistory
        case updateReadingProgress(Int)
        case refreshReadingProgress
        case fetchDownloadBadge
        case fetchDownloadBadgeDone(DownloadedGallery?)
        case fetchDownloadFolders
        case fetchDownloadFoldersDone([String])
        case createDefaultFolder
        case createDefaultFolderDone(Result<Void, AppError>)
        case observeDownload
        case observeDownloadDone(DownloadedGallery?)
        case loadLocalPreviewURLs
        case loadLocalPreviewURLsDone(requestID: UUID, urls: [Int: URL])
        case openReading
        case openReadingDone(Result<(download: DownloadedGallery, manifest: DownloadManifest), AppError>)
        case runLaunchAutomationIfNeeded
        case startDownload(String)
        case startDownloadDone(Result<Void, AppError>)
        case toggleDownloadPause
        case toggleDownloadPauseDone(Result<Void, AppError>)
        case retryDownload(DownloadStartMode)
        case retryDownloadDone(Result<Void, AppError>)
        case deleteDownload
        case deleteDownloadDone(Result<Void, AppError>)
        case fetchGalleryDetail
        case fetchGalleryDetailDone(Result<GalleryDetailResponse, AppError>)
        case fetchVersionMetadataIfNeeded
        case fetchVersionMetadataDone(Result<DownloadVersionMetadata?, AppError>)
        case rateGallery
        case rateGalleryDone(Result<Void, AppError>)
        case favorGallery(Int)
        case favorGalleryDone(Result<Void, AppError>, favIndex: Int)
        case changeFavoriteCategory(Int)
        case changeFavoriteCategoryDone(Result<Void, AppError>, favIndex: Int)
        case unfavorGallery
        case unfavorGalleryDone(Result<Void, AppError>)
        case openFavoriteCategoryPicker
        case favoriteCategoryPickerSelected(Int)
        case openMacDownloadMenu
        case openMacFavoriteMenu
        case presentErrorInfo(ErrorInfo)
        case moderation(CommentModerationReducer.Action)
        case voteTag(tag: String, weight: Int)
        /// A tag's Add to My Tags: opens Add Tag with the tag filled in, for the tag set last chosen on My Tags.
        case addTagToMyTagsTapped(name: String)
        /// A tag's Edit in My Tags: opens Edit Tag for the tag, in the tag set last chosen on My Tags.
        case editTagInMyTagsTapped(tagID: Int)
        /// A tag's Remove from My Tags: removes the tag from the tag set last chosen on My Tags, at once.
        case removeTagFromMyTags(tagID: Int)
        case removeTagFromMyTagsDone(Result<MyTagsPage, AppError>)
        case toast(PresentationAction<Never>)
        /// A vote cast from a comment card's menu; the same vote the comments screen sends.
        case voteComment(commentID: String, vote: Int)
        case voteCommentDone(commentID: String, result: Result<GalleryCommentVoteResponse, AppError>)
        /// The site's answer to a vote cast on the comments screen, which the host forwards here so the card shows it.
        case applyCommentVote(commentID: String, score: Int, vote: Int)
        case anyGalleryOpsDone(Result<Void, AppError>)
    }

    // Not `private`: the reducer body is split across sibling extension files (`+Actions`,
    // `+Download`), and `private` type members are invisible to extensions in other files. Every
    // dependency this reducer vends is declared internal for exactly that reason; the analytics
    // emission sites live in `navigationReducer` and `downloadReducer`, both in other files.
    @Dependency(\.analyticsClient) var analyticsClient
    @Dependency(\.clipboardClient) var clipboardClient
    @Dependency(\.downloadClient) var downloadClient
    @Dependency(\.favoritesClient) var favoritesClient
    @Dependency(\.galleryClient) var galleryClient
    @Dependency(\.hapticsClient) var hapticsClient
    @Dependency(\.cookieClient) var cookieClient
    @Dependency(\.myTagsClient) var myTagsClient
    @Dependency(\.appLaunchAutomationClient) var appLaunchAutomationClient
    @Dependency(\.date) var date

    public init() {}

    public var body: some Reducer<State, Action> { galleryBody }
}

// MARK: - Reducer Body
extension GalleryReducer {
    @ReducerBuilder<State, Action>
    var galleryBody: some Reducer<State, Action> {
        // Combined so the error observer sees writes from every Detail sub-reducer, not just the last one.
        CombineReducers {
            BindingReducer()
            Scope(\.moderation, action: \.moderation, CommentModerationReducer.init)
            navigationReducer
            uiReducer
            syncReducer
            downloadReducer
            fetchReducer
            galleryOpsReducer
                .ifLet(\.$destination, action: \.destination)
                .ifLet(\.$inspector, action: \.inspector)
                .ifLet(\.$alert, action: \.alert)
            myTagsReducer
                .ifLet(\.$toast, action: \.toast)
        }
        .signalsErrors(of: \.loadingState.failed, on: .detail)
    }
}

// MARK: - Helpers
extension GalleryReducer {
    public static var defaultUsesTrailingInspector: Bool {
        #if os(macOS) || os(visionOS)
        true
        #else
        false
        #endif
    }

    public static func ratingValue(
        locationX: CGFloat,
        width: CGFloat,
        layoutDirection: LayoutDirection
    ) -> Int {
        guard width > 0 else { return 1 }
        let effectiveX = layoutDirection == .rightToLeft ? width - locationX : locationX
        let raw = Int(floor((effectiveX / width) * 10)) + 1
        return min(max(raw, 1), 10)
    }

    public func applyDownload(_ download: DownloadedGallery?, state: inout State) -> Bool {
        let badge = download?.badge
        let didChangeBadge = badge != state.downloadBadge || !state.hasLoadedDownloadBadge
        state.downloadBadge = badge
        state.downloadFailureCode = download?.lastError?.code
        state.downloadIsIncomplete = download?.isIncomplete ?? false
        if badge != nil { state.isPreparingDownload = false }
        state.hasLoadedDownloadBadge = true
        state.shouldCheckForRemoteUpdates = badge != nil
        if badge == nil {
            state.galleryVersionMetadata = nil
            state.didRequestVersionMetadata = false
        }
        return didChangeBadge
    }

    func shouldRequestVersionMetadata(state: State) -> Bool {
        state.galleryDetail != nil
            && state.shouldCheckForRemoteUpdates
            && !state.didRequestVersionMetadata
    }
}

extension GalleryReducer.State {
    /// Records the favorites slot the site just accepted (`nil` after an unfavorite) on the gallery, its detail,
    /// and the shared session overlay so the header heart and all open screens reflect the confirmed state.
    mutating func setFavoriteSlot(_ slot: Int?) {
        let name = slot.map({ user.getFavoriteCategory(index: $0) })
        gallery.favoriteTagIndex = slot
        gallery.favoriteTagName = name
        galleryDetail?.favoriteTagIndex = slot
        galleryDetail?.favoriteTagName = name
        if let slot, (0...9).contains(slot) {
            galleryDetail?.isFavorited = true
            $favoriteMarks.withLock {
                $0[gid] = .favorited(slot)
            }
        } else {
            galleryDetail?.isFavorited = false
            $favoriteMarks.withLock {
                $0[gid] = .notFavorited
            }
        }
    }

    /// Takes the favorite slot and the user's own rating from a freshly fetched detail page, which is the site's
    /// word on both. The page names its slot and the parser reads the number off the slot's icon; a renamed slot
    /// whose icon could not be read is found through the user's own folder names. A page that no longer says
    /// favorite clears a slot kept from before.
    mutating func applyFavoriteState(from detail: GalleryDetail) {
        var resolved = detail
        if detail.isFavorited, let name = detail.favoriteTagName {
            resolved.favoriteTagIndex = detail.favoriteTagIndex ?? user.favoriteSlot(named: name)
        } else if !detail.isFavorited {
            resolved.favoriteTagIndex = nil
            resolved.favoriteTagName = nil
        }
        galleryDetail = resolved
        gallery.favoriteTagIndex = resolved.favoriteTagIndex
        gallery.favoriteTagName = resolved.favoriteTagName
        gallery.hasRated = detail.userRating > 0
        if let slot = resolved.favoriteTagIndex, (0...9).contains(slot) {
            $favoriteMarks.withLock {
                $0[gid] = .favorited(slot)
            }
        } else if !resolved.isFavorited {
            $favoriteMarks.withLock {
                $0[gid] = .notFavorited
            }
        }
    }

    // Pre-populated from a local download so a downloaded gallery renders instantly and offline;
    // the live download observation keeps the state in sync afterwards. Shared by the Downloads
    // tab's inline push and the app-level modal presentation (iPad / deep link).
    public init(seededFrom download: DownloadedGallery, heroOrigin: GalleryHeroID? = nil) {
        self.init(gallery: download.gallery, heroOrigin: heroOrigin)
        _ = GalleryReducer().applyDownload(download, state: &self)
    }
}

extension GalleryReducer.Destination.State: Equatable {}
