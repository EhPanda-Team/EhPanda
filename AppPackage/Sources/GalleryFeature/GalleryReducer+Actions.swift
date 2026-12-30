import AnalyticsClient
import AppComponents
import AppModels
import AppTools
import ClipboardClient
import ComposableArchitecture
import CookieClient
import Foundation
import HapticsClient
import NetworkingFeature
import ReadingFeature
import Sharing

// MARK: - Navigation & UI Action Handlers
extension GalleryReducer {
    var navigationReducer: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .binding(\.isInspectorPresented):
                if state.wantsInspectorFromBinding {
                    state.wantsInspectorFromBinding = false
                    return openInspector(kind: state.lastInspectorKind, state: &state)
                }
                return .none

            case .binding:
                return .none

            case .delegate:
                return .none

            case .inspector(.presented(.comments(.delegate(let delegate)))):
                switch delegate {
                case let .pushGallery(gallery, deepLink):
                    return .send(.delegate(.pushGallery(gallery: gallery, deepLink: deepLink)))
                case .performedCommentAction:
                    return .send(.fetchGalleryDetail)
                case let .commentVoted(_, commentID, score, vote):
                    return .send(.applyCommentVote(commentID: commentID, score: score, vote: vote))
                }

            case .inspector(.presented(.archives(.delegate(.openLogin)))),
                 .destination(.presented(.archives(.delegate(.openLogin)))):
                return .send(.delegate(.openLogin))

            case .inspector:
                return .none

            case .toggleInspector:
                if state.inspector != nil {
                    state.inspector = nil
                    state.hasUserCollapsedInspector = true
                    return .none
                }
                state.hasUserCollapsedInspector = false
                return openInspector(kind: state.lastInspectorKind, state: &state)

            case .dismissInspector:
                state.inspector = nil
                state.hasUserCollapsedInspector = true
                return .none

            case .galleryInfoButtonTapped:
                guard let galleryDetail = state.galleryDetail else { return .none }
                if state.usesTrailingInspector {
                    return openInspector(kind: .galleryInfo, state: &state)
                }
                return .send(.delegate(.pushGalleryInfo(gallery: state.gallery, galleryDetail: galleryDetail)))

            case .previewsButtonTapped:
                return .send(.delegate(.pushPreviews(
                    gallery: state.gallery,
                    previewConfig: state.previewConfig,
                    language: state.galleryDetail?.language
                )))

            case .commentsButtonTapped(let scrollCommentID):
                guard let galleryURL = state.gallery.galleryURL else { return .none }
                if state.usesTrailingInspector {
                    return openCommentsInspector(
                        galleryURL: galleryURL,
                        scrollCommentID: scrollCommentID,
                        state: &state
                    )
                }
                return .send(.delegate(.pushComments(
                    gid: state.gid, token: state.gallery.token, apiKey: state.apiKey,
                    galleryURL: galleryURL, comments: state.galleryComments,
                    scrollCommentID: scrollCommentID
                )))

            case .fetchGalleryDetailDone(.success(let response)):
                if state.usesTrailingInspector {
                    if case .comments(let commentID) = state.pendingDeepLink {
                        state.pendingDeepLink = nil
                        return .send(.commentsButtonTapped(scrollCommentID: commentID))
                    }
                    if state.inspector == nil && !state.hasUserCollapsedInspector {
                        state.galleryDetail = response.galleryDetail
                        state.apiKey = response.apiKey
                        state.galleryComments = response.galleryState.comments
                        return openInspector(kind: state.lastInspectorKind, state: &state)
                    }
                    switch state.inspector {
                    case .comments(var commentsState):
                        commentsState.apiKey = response.apiKey
                        commentsState.comments = response.galleryState.comments
                        state.inspector = .comments(commentsState)
                    case .galleryInfo:
                        state.inspector = .galleryInfo(.init(
                            gallery: state.gallery,
                            galleryDetail: response.galleryDetail
                        ))
                    case .archives(let archivesState):
                        if archivesState.hathArchives.isEmpty,
                           archivesState.loadingState != .loading,
                           cookieClient.didLogin,
                           let galleryURL = state.gallery.galleryURL,
                           let archiveURL = response.galleryDetail.archiveURL {
                            return .send(.inspector(.presented(.archives(.fetchArchive(
                                gid: state.gid, galleryURL: galleryURL, archiveURL: archiveURL
                            )))))
                        }
                    default:
                        break
                    }
                }
                return .none

            case .destination(.presented(.reading(.onPerformDismiss))):
                return .send(.destination(.dismiss))

            // The reader flushed its page into the history before this dismissal reached the host, so the Read
            // button's page is read back now rather than left at where the screen opened.
            case .destination(.dismiss):
                if case .reading = state.destination {
                    state.readingProgress = savedReadingProgress(of: state.gallery)
                }
                return .none

            case .destination:
                return .none

            case .presentReading:
                let readingState = ReadingReducer.State(
                    gallery: state.gallery, previewConfig: state.previewConfig,
                    language: state.galleryDetail?.language
                )
                if state.usesMacWindowRouting {
                    return .send(.delegate(.openMacReader(readingState)))
                }
                state.destination = .reading(readingState)
                return .send(.destination(.presented(.reading(.onPresented))))

            case .refreshReadingProgress:
                state.readingProgress = savedReadingProgress(of: state.gallery)
                return .none

            // Presenting each of these sheets is what starts its fetch, replacing the sheet views'
            // former `onAppear`. The archive request needs both URLs the sheet renders from, so a
            // tap without them presents an empty sheet exactly as it did before.
            case .archivesButtonTapped:
                if state.usesTrailingInspector {
                    return openInspector(kind: .archives, state: &state)
                }
                state.destination = .archives(ArchivesReducer.State())
                guard cookieClient.didLogin,
                      let galleryURL = state.gallery.galleryURL,
                      let archiveURL = state.galleryDetail?.archiveURL
                else { return .none }
                return .send(.destination(.presented(.archives(.fetchArchive(
                    gid: state.gid, galleryURL: galleryURL, archiveURL: archiveURL
                )))))

            case .torrentsButtonTapped:
                if state.usesTrailingInspector {
                    return openInspector(kind: .torrents, state: &state)
                }
                state.destination = .torrents(TorrentsReducer.State())
                return .send(.destination(.presented(.torrents(.fetchGalleryTorrents(
                    gid: state.gid, token: state.gallery.token
                )))))

            case .folderManagerButtonTapped:
                state.destination = .folderManager(FolderManagerReducer.State())
                if state.usesTrailingInspector {
                    return .merge(
                        .send(.destination(.presented(.folderManager(.fetchFolders)))),
                        .send(.destination(.presented(.folderManager(.setEditingField(.newFolder)))))
                    )
                }
                return .send(.destination(.presented(.folderManager(.fetchFolders))))

            case .shareButtonTapped(let url):
                state.destination = .share(url)
                return .none

            case .moderation(.delegate(.openReportForm(let form))):
                state.destination = .reportForm(form)
                // Presenting the form is what reads the site's form, replacing a view lifecycle hook.
                return .send(.destination(.presented(.reportForm(.task))))

            case .moderation(.delegate(.didBlock(let memberID))):
                state.moderation.collapseComments(by: memberID, in: state.galleryComments)
                return .none

            case .presentNewDawn(let greeting):
                state.destination = .newDawn(greeting)
                return .none

            case .openFavoriteCategoryPicker:
                guard cookieClient.didLogin else { return .none }
                let status = state.favoriteStatus
                guard status.isFavorited else { return .none }
                state.destination = .favoriteCategoryPicker(.changeAllowingRemoval(status.slot))
                return .none

            case .favoriteCategoryPickerSelected(let slot):
                let currentSlot = state.favoriteStatus.slot
                state.destination = nil
                if currentSlot == slot {
                    return .send(.unfavorGallery)
                }
                return .send(.changeFavoriteCategory(slot))

            case .openMacDownloadMenu:
                state.macOpenDownloadMenuRequestID += 1
                return .none

            case .openMacFavoriteMenu:
                state.macOpenFavoriteMenuRequestID += 1
                return .none

            case .presentErrorInfo(let errorInfo):
                state.destination = .errorInfo(errorInfo)
                return .none

            case .tagDetailButtonTapped(let tagDetail):
                // No emission here: this presents an informational sheet about a tag, not a search,
                // and `TagDetail` carries no namespace to emit. Tag-search analytics lives in
                // `.tagSearchTapped` below.
                if state.usesTrailingInspector {
                    return openInspector(kind: .tagDetail(tagDetail), state: &state)
                }
                state.destination = .tagDetail(tagDetail)
                return .none

            case .tagSearchTapped(let keyword, let namespace):
                // The namespace rides on the action instead of being recovered from `keyword`:
                // parsing the assembled search keyword back apart would put tag text on the analytics
                // path, which the never-send list (D-06) forbids. The keyword still reaches the same
                // delegate unchanged, in this same reducer turn, so the search behavior is untouched.
                return .merge(
                    .run(operation: { _ in analyticsClient.send(.tagTapped(namespace: namespace)) }),
                    .send(.delegate(.pushGallerySearch(keyword)))
                )

            case .onPresented:
                return handleOnPresented(state: &state)

            case .didLoginChanged(let isLoggedIn):
                return handleDidLoginChanged(isLoggedIn, state: &state)

            default:
                return .none
            }
        }
    }

    private func handleDidLoginChanged(_ isLoggedIn: Bool, state: inout State) -> Effect<Action> {
        guard isLoggedIn else {
            if case .archives = state.inspector {
                state.inspector = .archives(ArchivesReducer.State())
            }
            if case .archives = state.destination {
                state.destination = .archives(ArchivesReducer.State())
            }
            return .none
        }
        var effects: [Effect<Action>] = [.send(.fetchGalleryDetail)]
        if case .archives(let archivesState) = state.inspector,
           archivesState.hathArchives.isEmpty,
           let galleryURL = state.gallery.galleryURL,
           let archiveURL = state.galleryDetail?.archiveURL {
            effects.append(.send(.inspector(.presented(.archives(.fetchArchive(
                gid: state.gid, galleryURL: galleryURL, archiveURL: archiveURL
            ))))))
        }
        if case .archives(let archivesState) = state.destination,
           archivesState.hathArchives.isEmpty,
           let galleryURL = state.gallery.galleryURL,
           let archiveURL = state.galleryDetail?.archiveURL {
            effects.append(.send(.destination(.presented(.archives(.fetchArchive(
                gid: state.gid, galleryURL: galleryURL, archiveURL: archiveURL
            ))))))
        }
        return .merge(effects)
    }

    private func openInspector(kind: GalleryInspectorKind, state: inout State) -> Effect<Action> {
        state.hasUserCollapsedInspector = false
        switch kind {
        case .galleryInfo:
            guard let galleryDetail = state.galleryDetail else { return .none }
            state.lastInspectorKind = .galleryInfo
            state.inspector = .galleryInfo(.init(gallery: state.gallery, galleryDetail: galleryDetail))
            return .none

        case .archives:
            state.lastInspectorKind = .archives
            state.inspector = .archives(ArchivesReducer.State())
            guard cookieClient.didLogin,
                  let galleryURL = state.gallery.galleryURL,
                  let archiveURL = state.galleryDetail?.archiveURL
            else { return .none }
            return .send(.inspector(.presented(.archives(.fetchArchive(
                gid: state.gid, galleryURL: galleryURL, archiveURL: archiveURL
            )))))

        case .torrents:
            state.lastInspectorKind = .torrents
            state.inspector = .torrents(TorrentsReducer.State())
            return .send(.inspector(.presented(.torrents(.fetchGalleryTorrents(
                gid: state.gid, token: state.gallery.token
            )))))

        case .tagDetail(let tagDetail):
            state.lastInspectorKind = .tagDetail(tagDetail)
            state.inspector = .tagDetail(tagDetail)
            return .none

        case .comments:
            guard let galleryURL = state.gallery.galleryURL else { return .none }
            return openCommentsInspector(galleryURL: galleryURL, scrollCommentID: nil, state: &state)
        }
    }

    private func openCommentsInspector(
        galleryURL: URL,
        scrollCommentID: String?,
        state: inout State
    ) -> Effect<Action> {
        state.hasUserCollapsedInspector = false
        state.lastInspectorKind = .comments
        state.inspector = .comments(.init(
            gid: state.gid,
            token: state.gallery.token,
            apiKey: state.apiKey,
            galleryURL: galleryURL,
            comments: state.galleryComments,
            scrollCommentID: scrollCommentID
        ))
        return .send(.inspector(.presented(.comments(.onPresented))))
    }

    /// The page the browsing history has saved for `gallery`; 0 when it was never read.
    private func savedReadingProgress(of gallery: Gallery) -> Int {
        @Shared(.galleryHistory) var galleryHistory
        return galleryHistory.readingProgress(gid: gallery.id)
    }

    // Presentation-driven lifecycle: every host sends `.onPresented` in the same state transition
    // that installs this screen (a stack push or the app-level modal), replacing the former view
    // `onAppear`. Presentation fires once per screen instead of once per appearance, so the
    // per-visit reset below is the reset for the whole screen's life; `state.gid` no longer needs
    // passing in because `State.init` derives it from the seeded gallery.
    private func handleOnPresented(state: inout State) -> Effect<Action> {
        state.gallery = state.gallery.applying(favoriteMarks: state.favoriteMarks, user: state.user)
        state.isPreparingDownload = false
        state.hasLoadedDownloadBadge = false
        state.didRunLaunchAutomation = false
        state.localPreviewURLs = .init()
        state.readingProgress = savedReadingProgress(of: state.gallery)
        // The gallery is already seeded from the pushing context, so we record the visit and fetch
        // the (always network-sourced) detail directly.
        return .merge(
            .send(.saveGalleryHistory),
            .send(.fetchGalleryDetail),
            .send(.fetchDownloadBadge),
            .send(.fetchDownloadFolders),
            .send(.observeDownload),
            .send(.loadLocalPreviewURLs)
        )
    }

    var uiReducer: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .toggleShowFullTitle:
                state.showsFullTitle.toggle()
                return .run(operation: { _ in await hapticsClient.generateFeedback(.soft) })

            case .toggleShowUserRating:
                state.showsUserRating.toggle()
                return .run(operation: { _ in await hapticsClient.generateFeedback(.soft) })

            case .copyText(let text):
                state.toast = .copiedToClipboardSucceeded
                return .merge(
                    .run(operation: { _ in clipboardClient.saveText(text) }),
                    .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.success) })
                )

            case .updateRating(let value):
                state.updateRating(value: value)
                return .none

            case .confirmRating(let value):
                state.updateRating(value: value)
                return .merge(
                    .send(.rateGallery),
                    .run(operation: { _ in await hapticsClient.generateFeedback(.soft) }),
                    .run { send in
                        try await Task.sleep(for: .seconds(1))
                        await send(.confirmRatingDone)
                    }
                )

            case .confirmRatingDone:
                state.showsUserRating = false
                return .none

            default:
                return .none
            }
        }
    }

    var syncReducer: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .syncGreeting(let greeting):
                // Greeting is a session-only in-memory shared slot (resets each launch). Merge through
                // the newer-only rule so a stale detail-page greeting can't clobber a fresher Setting
                // fetch.
                @Shared(.greeting) var sharedGreeting
                $sharedGreeting.withLock({ $0.mergeNewer(greeting) })
                return .none

            case .saveGalleryHistory:
                @Shared(.galleryHistory) var galleryHistory
                $galleryHistory.withLock {
                    $0.recordGalleryOpen(gid: state.gallery.id, token: state.gallery.token, date: date.now)
                }
                return .none

            case .updateReadingProgress(let progress):
                state.pendingRequestedPage = progress
                @Shared(.galleryHistory) var galleryHistory
                $galleryHistory.withLock {
                    $0.updateReadingProgress(
                        gid: state.gallery.id, token: state.gallery.token, progress: progress, date: date.now
                    )
                }
                return .none

            default:
                return .none
            }
        }
    }

}
