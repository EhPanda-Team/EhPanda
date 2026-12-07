import AppComponents
import AppModels
import ComposableArchitecture
import CookieClient
import MyTagEditor
import MyTagsClient
import Resources

// MARK: - My Tags
extension GalleryReducer {
    /// A tag's My Tags items (port of PR 462 item 10, design approved 2026-11-22). Add to My Tags opens Add Tag with
    /// the tag filled in, for the tag set last chosen on My Tags, and says so once the tag is added; Edit in My Tags
    /// opens Edit Tag for a tag that set holds, with the credentials of this page (the editor writes an accepted edit
    /// into the cached My Tags, and My Tags shows no toast for it either); Remove from My Tags removes the tag from
    /// that set at once and takes the page the site answered with into the cached My Tags.
    var myTagsReducer: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .addTagToMyTagsTapped(let name):
                guard let tagSet = state.user.myTags?.selectedTagSet else { return .none }
                state.destination = .myTagEditor(
                    MyTagEditorReducer.State(adding: name, isNameEditable: false, tagSet: tagSet)
                )
                return .none

            case .editTagInMyTagsTapped(let tagID):
                // The pair the gallery page's tag votes send: its key, and the member id of the signed-in host.
                guard let tagSet = state.user.myTags?.selectedTagSet,
                      let tag = tagSet.tags.first(where: { $0.id == tagID }),
                      let apiuid = Int(cookieClient.apiuid(host: state.setting.galleryHost)),
                      !state.apiKey.isEmpty
                else { return .none }
                state.destination = .myTagEditor(
                    MyTagEditorReducer.State(editing: tag, tagSet: tagSet, apiuid: apiuid, apikey: state.apiKey)
                )
                return .none

            // Only an add says "Added to My Tags"; a saved edit shows the chip's new look.
            case .destination(.presented(.myTagEditor(.delegate(.saved)))):
                if case .myTagEditor(let editor) = state.destination, editor.isAdding {
                    state.toast = .success(caption: .myTagsAdded)
                }
                return .none

            case .removeTagFromMyTags(let tagID):
                guard let tagSetID = state.user.myTags?.selectedTagSet?.id else { return .none }
                let host = state.setting.galleryHost
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await myTagsClient.removeTags(host, [tagID], tagSetID)
                    }
                    await send(.removeTagFromMyTagsDone(result))
                }
                .cancellable(id: CancelID.myTags(state.cancellationGalleryID))

            // The page the site answered with is the set as it now is, so the cache takes it even from a refusal.
            case .removeTagFromMyTagsDone(.success(let page)):
                state.$user.withLock({ $0.myTags = $0.myTags?.applying(page) })
                if let message = page.message {
                    state.alert = .failure(title: .RLocalizable.myTagsRemoveFailed, message: message)
                } else {
                    state.toast = .success(caption: .RLocalizable.myTagsRemoved)
                }
                return .none

            case .removeTagFromMyTagsDone(.failure(let error)):
                state.alert = .failure(title: .RLocalizable.myTagsRemoveFailed, message: error.alertText)
                return .none

            default:
                return .none
            }
        }
    }
}
