import AppComponents
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import FavoritesClient
import Foundation
import GalleryClient
import HapticsClient
import NetworkingFeature

// MARK: - Fetch & Gallery Ops Action Handlers
extension GalleryReducer {
    var fetchReducer: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .fetchGalleryDetail:
                guard state.loadingState != .loading,
                      let galleryURL = state.gallery.galleryURL
                else { return .none }
                let galleryID = state.gallery.id
                state.loadingState = .loading
                state.didRequestVersionMetadata = false
                state.galleryVersionMetadata = nil
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await galleryClient.fetchGalleryDetail(galleryID, galleryURL)
                    }
                    await send(.fetchGalleryDetailDone(result))
                }
                .cancellable(id: CancelID.fetchGalleryDetail(state.cancellationGalleryID))

            case .fetchGalleryDetailDone(let result):
                state.loadingState = .idle
                switch result {
                case .success(let response):
                    var effects: [Effect<Action>] = [
                        .send(.fetchDownloadBadge)
                    ]
                    state.apiKey = response.apiKey
                    state.galleryDetail = response.galleryDetail
                    state.galleryTags = response.galleryState.tags
                    state.galleryPreviewURLs = response.galleryState.previewURLs
                    state.galleryComments = response.galleryState.comments
                    // A blocked poster seen under a new name keeps the block, and the list shows the new name.
                    state.moderation.refreshBlockedNames(from: response.galleryState.comments)
                    if let config = response.galleryState.previewConfig {
                        state.previewConfig = config
                    }
                    state.userRating = Int(response.galleryDetail.userRating * 2)
                    state.applyFavoriteState(from: response.galleryDetail)
                    if shouldRequestVersionMetadata(state: state) {
                        effects.append(.send(.fetchVersionMetadataIfNeeded))
                    }
                    if let greeting = response.greeting {
                        effects.append(.send(.syncGreeting(greeting)))
                        if !greeting.gainedNothing && state.setting.showNewDawnGreeting {
                            effects.append(.send(.presentNewDawn(greeting)))
                        }
                    }
                    if let deepLink = state.pendingDeepLink {
                        state.pendingDeepLink = nil
                        switch deepLink {
                        case .reading:
                            // The linking comment already wrote the reading progress synchronously to
                            // `@Shared(.galleryHistory)`, so the reader can open immediately.
                            effects.append(.send(.presentReading))
                        case .comments(let commentID):
                            if let galleryURL = state.gallery.galleryURL {
                                effects.append(.send(.delegate(.pushComments(
                                    gid: state.gallery.id, token: state.gallery.token, apiKey: state.apiKey,
                                    galleryURL: galleryURL, comments: state.galleryComments,
                                    scrollCommentID: commentID
                                ))))
                            }
                        }
                    }
                    return .merge(effects)
                case .failure(let error):
                    state.loadingState = .failed(error)
                }
                return .none

            case .fetchVersionMetadataIfNeeded:
                guard state.shouldCheckForRemoteUpdates,
                      !state.didRequestVersionMetadata,
                      state.galleryDetail != nil
                else {
                    return .none
                }
                state.didRequestVersionMetadata = true
                let gallery = state.gallery
                return .run { send in
                    let metadata = await downloadClient.fetchVersionMetadata(gallery.gid, gallery.token)
                    await send(.fetchVersionMetadataDone(.success(metadata)))
                    guard let metadata else { return }
                    let download = await downloadClient.updateRemoteVersion(gallery.gid, metadata)
                    await send(.fetchDownloadBadgeDone(download))
                }
                .cancellable(id: CancelID.fetchVersionMetadata(state.cancellationGalleryID), cancelInFlight: true)

            case .fetchVersionMetadataDone(let result):
                if case .success(let metadata) = result {
                    state.galleryVersionMetadata = metadata
                }
                return .none

            default:
                return .none
            }
        }
    }

    var galleryOpsReducer: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .rateGallery:
                guard let apiuid = Int(cookieClient.apiuid(host: state.setting.galleryHost)),
                      let gid = Int(state.gallery.id)
                else { return .none }
                let host = state.setting.galleryHost
                let apiKey = state.apiKey
                let token = state.gallery.token
                let rating = state.userRating
                return .run { [host, apiKey, token, rating] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await RateGalleryRequest(
                            host: host,
                            apiuid: apiuid,
                            apikey: apiKey,
                            gid: gid,
                            token: token,
                            rating: rating
                        )
                        .response()
                    }
                    await send(.rateGalleryDone(result))
                }
                .cancellable(id: CancelID.rateGallery(state.cancellationGalleryID))

            case .favorGallery(let favIndex):
                guard !state.isFavoriteActionInFlight else { return .none }
                state.isFavoriteActionInFlight = true
                let host = state.setting.galleryHost
                let gid = state.gallery.id
                let token = state.gallery.token
                return .run { [host, gid, token] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await favoritesClient.addFavorite(host, gid, token, favIndex)
                    }
                    await send(.favorGalleryDone(result, favIndex: favIndex))
                }
                .cancellable(id: CancelID.favoriteMutation(state.cancellationGalleryID))

            case .changeFavoriteCategory(let favIndex):
                guard !state.isFavoriteActionInFlight else { return .none }
                let currentSlot = state.galleryDetail?.favoriteTagIndex ?? state.gallery.favoriteTagIndex
                if currentSlot == favIndex {
                    return .send(.unfavorGallery)
                }
                state.isFavoriteActionInFlight = true
                let host = state.setting.galleryHost
                let gid = state.gallery.id
                return .run { [host, gid] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await favoritesClient.moveFavorite(host: host, gid: gid, to: favIndex)
                    }
                    await send(.changeFavoriteCategoryDone(result, favIndex: favIndex))
                }
                .cancellable(id: CancelID.favoriteMutation(state.cancellationGalleryID))

            case .unfavorGallery:
                guard !state.isFavoriteActionInFlight else { return .none }
                state.isFavoriteActionInFlight = true
                let host = state.setting.galleryHost
                let gid = state.gallery.id
                return .run { [host, gid] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await favoritesClient.removeFavorite(host: host, gid: gid)
                    }
                    await send(.unfavorGalleryDone(result))
                }
                .cancellable(id: CancelID.favoriteMutation(state.cancellationGalleryID))

            // A gesture the site accepted is applied at once (the favorite button's colour, the rated mark); the
            // detail page the success then refetches confirms it.
            case .rateGalleryDone(let result):
                if case .success = result {
                    state.gallery.hasRated = true
                }
                return .send(.anyGalleryOpsDone(result))

            case .favorGalleryDone(let result, let favIndex):
                state.isFavoriteActionInFlight = false
                switch result {
                case .success:
                    state.setFavoriteSlot(favIndex)
                    return .merge(
                        .send(.fetchGalleryDetail),
                        .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.success) })
                    )
                case .failure(let error):
                    state.toast = .favoritesFailure(.add, gid: state.gid, error: error)
                    return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })
                }

            case .changeFavoriteCategoryDone(let result, let favIndex):
                state.isFavoriteActionInFlight = false
                switch result {
                case .success:
                    state.setFavoriteSlot(favIndex)
                    return .merge(
                        .send(.fetchGalleryDetail),
                        .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.success) })
                    )
                case .failure(let error):
                    state.toast = .favoritesFailure(.changeCategory, gid: state.gid, error: error)
                    return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })
                }

            case .unfavorGalleryDone(let result):
                state.isFavoriteActionInFlight = false
                switch result {
                case .success:
                    state.setFavoriteSlot(nil)
                    return .merge(
                        .send(.fetchGalleryDetail),
                        .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.success) })
                    )
                case .failure(let error):
                    state.toast = .favoritesFailure(.remove, gid: state.gid, error: error)
                    return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })
                }

            case .postComment(let galleryURL):
                guard !state.commentContent.isEmpty else { return .none }
                return .run { [commentContent = state.commentContent] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await CommentGalleryRequest(
                            content: commentContent,
                            galleryURL: galleryURL
                        )
                        .response()
                    }
                    await send(.anyGalleryOpsDone(result))
                }
                .cancellable(id: CancelID.postComment(state.cancellationGalleryID))

            // The reducer, not the view, closes the editor: a matching comment keeps it open with the
            // text as typed while the warning is up (D-12, P-8). Nothing is sent before the decision.
            case .postTapped:
                guard case .postComment = state.destination else { return .none }
                if CommentFilter.matches(state.commentContent, terms: commentFilterTerms) {
                    state.moderation.presentPostingWarning()
                    return .none
                }
                return postAndDismiss(state: state)

            case .moderation(.delegate(.post)):
                guard case .postComment = state.destination else { return .none }
                return postAndDismiss(state: state)

            case .moderation(.delegate(.resumeEditing)):
                state.postCommentFocused = true
                return .none

            case .voteTag(let tag, let vote):
                guard let apiuid = Int(cookieClient.apiuid(host: state.setting.galleryHost)),
                      let gid = Int(state.gallery.id)
                else { return .none }
                let host = state.setting.galleryHost
                let apiKey = state.apiKey
                let token = state.gallery.token
                return .run { [host, apiKey, token] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await VoteGalleryTagRequest(
                            host: host,
                            apiuid: apiuid,
                            apikey: apiKey,
                            gid: gid,
                            token: token,
                            tag: tag,
                            vote: vote
                        )
                        .response()
                    }
                    await send(.anyGalleryOpsDone(result))
                }
                .cancellable(id: CancelID.voteTag(state.cancellationGalleryID))

            case .voteComment(let commentID, let vote):
                guard let apiuid = Int(cookieClient.apiuid(host: state.setting.galleryHost)),
                      let gid = Int(state.gallery.id), let commentIDValue = Int(commentID)
                else { return .none }
                let host = state.setting.galleryHost
                let apiKey = state.apiKey
                let token = state.gallery.token
                return .run { [host, apiKey, token] send in
                    let result = await CommentVoteRequest.response(for: VoteGalleryCommentRequest(
                        host: host, apiuid: apiuid, apikey: apiKey, gid: gid, token: token,
                        commentID: commentIDValue, commentVote: vote
                    ))
                    await send(.voteCommentDone(commentID: commentID, result: result))
                }
                .cancellable(id: CancelID.voteComment(state.cancellationGalleryID))

            // The site answers with the comment's new score and the user's vote, which the card shows at once; a
            // failed vote changes nothing.
            case .voteCommentDone(let commentID, let result):
                switch result {
                case .success(let response):
                    state.galleryComments.applyVote(commentID: commentID, score: response.score, vote: response.vote)
                    return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.success) })
                case .failure:
                    return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })
                }

            case .applyCommentVote(let commentID, let score, let vote):
                state.galleryComments.applyVote(commentID: commentID, score: score, vote: vote)
                return .none

            case .anyGalleryOpsDone(let result):
                if case .success = result {
                    return .merge(
                        .send(.fetchGalleryDetail),
                        .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.success) })
                    )
                }
                return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })

            default:
                return .none
            }
        }
    }

    /// Sends the editor's comment, then closes the editor; without a gallery URL there is nothing to send.
    private func postAndDismiss(state: State) -> Effect<Action> {
        guard let galleryURL = state.gallery.galleryURL else { return .send(.destination(.dismiss)) }
        return .run { send in
            await send(.postComment(galleryURL))
            await send(.destination(.dismiss))
        }
    }
}
