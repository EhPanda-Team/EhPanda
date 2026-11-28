import AppComponents
import AppModels
import ComposableArchitecture
import Foundation
import MyTagsClient
import Resources
import SwiftUI

/// Select mode and the move and delete of the selected tags (quick 261126-wzj), reduced apart from the page's other
/// cases: one reducer body for all of them is more than the compiler type-checks in reasonable time. The Delete
/// confirmation is this domain's own presentation, so it is scoped here with its cases.
extension MyTagsFeature {
    var selectedTagsReducer: some ReducerOf<Self> {
        Reduce<State, Action> { state, action in
            switch action {
            // Select starts select mode with nothing selected (J-2).
            case .selectTapped:
                guard !state.isSelecting, state.canStartSelecting else { return .none }
                state.isSelecting = true
                state.selectedTagIDs = []
                return .none

            // The context menu's Select starts select mode with its row selected (J-2).
            case .selectTagTapped(let tag):
                guard !state.isSelecting, state.canStartSelecting,
                      state.selectedTagSet?.tags.contains(where: { $0.id == tag.id }) == true
                else { return .none }
                state.isSelecting = true
                state.selectedTagIDs = [tag.id]
                return .none

            // The list's selection, kept to the shown set's tags (P-8), and left as it is while a move or a delete is
            // on its way: the rows take no input (J-8).
            case .tagSelectionChanged(let tagIDs):
                guard state.isSelecting, !state.isChangingSelectedTags else { return .none }
                state.selectedTagIDs = tagIDs.intersection(state.selectedTagSet?.tags.map(\.id) ?? [])
                return .none

            // Select All and Deselect All (J-2).
            case .selectAllTapped:
                guard state.isSelecting, !state.isChangingSelectedTags else { return .none }
                state.selectedTagIDs = Set(state.selectedTagSet?.tags.map(\.id) ?? [])
                return .none

            case .deselectAllTapped:
                guard state.isSelecting, !state.isChangingSelectedTags else { return .none }
                state.selectedTagIDs = []
                return .none

            // Done ends select mode (J-2).
            case .selectDoneTapped:
                guard state.isSelecting, !state.isChangingSelectedTags else { return .none }
                endSelecting(&state)
                return .none

            // Only to another set the Move menu lists, with tags selected, and not while a move or a delete is on its
            // way (J-3, J-6). The tags go in the page's order, from the shown set's page.
            case .moveTagsTapped(let targetTagSetID):
                guard state.canMoveTags, let tagSet = state.selectedTagSet,
                      state.moveTargets.contains(where: { $0.id == targetTagSetID })
                else { return .none }
                let tagIDs = state.selectedTags.map(\.id)
                state.selectedTagsRequest = .move
                let host = state.setting.galleryHost
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await myTagsClient.moveTags(host, tagIDs, tagSet.id, targetTagSetID)
                    }
                    // The rows leave with the list's animation.
                    await send(
                        .moveTagsDone(
                            tagSetID: tagSet.id, targetTagSetID: targetTagSetID, tagIDs: tagIDs, result: result
                        ),
                        animation: .default
                    )
                }

            case .moveTagsDone(let tagSetID, let targetTagSetID, let tagIDs, .success(let page)):
                return selectedTagsChanged(
                    &state,
                    page: page,
                    change: SelectedTagsChange(
                        tagSetID: tagSetID, tagIDs: tagIDs, source: .moveTags, title: .myTagsMoveFailed
                    ),
                    followUp: fetchMoveTarget(targetTagSetID, host: state.setting.galleryHost)
                )

            case .moveTagsDone(_, _, _, .failure(let error)):
                state.selectedTagsRequest = nil
                return presentFailure(&state, .moveTags, title: .myTagsMoveFailed, error: error)

            // The target set's page, read after a move took, so the cache holds the moved tags there too, for their My
            // Tags symbol (G-1 of quick 261126-wzj). It never changes the shown set: the page shows the set the tags
            // left.
            case .moveTargetFetched(.success(let page)):
                take(page, into: &state)
                return .none

            // A failed background read changes nothing: no loading view, no alert, no Log In; the cache keeps the
            // target set as it was until the next full read (G-1).
            case .moveTargetFetched(.failure):
                return .none

            // Delete asks first, as the site does (J-4); the confirmation names the set and the tags.
            case .deleteTagsTapped:
                guard state.canDeleteTags, let tagSet = state.selectedTagSet else { return .none }
                let tagIDs = state.selectedTags.map(\.id)
                state.deleteTagsDialog = ConfirmationDialogState(titleVisibility: .hidden) {
                    TextState(localized: .myTagsDeleteTags(count: tagIDs.count))
                } actions: {
                    ButtonState(role: .destructive, action: .delete(tagSetID: tagSet.id, tagIDs: tagIDs)) {
                        TextState(localized: .myTagsDeleteTags(count: tagIDs.count))
                    }
                    ButtonState(role: .cancel) {
                        TextState(localized: .RLocalizable.cancel)
                    }
                } message: {
                    TextState(localized: .myTagsDeleteTagsMessage(count: tagIDs.count, tagSet.name))
                }
                return .none

            // Only the tags the confirmation names, of the set it was opened for while it is still shown, and not
            // while a move or a delete is on its way (J-6); the mass form deletes with target 0.
            case .deleteTagsDialog(.presented(.delete(let tagSetID, let tagIDs))):
                guard state.isSelecting, !state.isChangingSelectedTags,
                      state.selectedTagSet?.id == tagSetID, !tagIDs.isEmpty
                else { return .none }
                state.selectedTagsRequest = .delete
                let host = state.setting.galleryHost
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await myTagsClient.removeTags(host, tagIDs, tagSetID)
                    }
                    // The rows leave with the list's animation.
                    await send(.deleteTagsDone(tagSetID: tagSetID, tagIDs: tagIDs, result: result), animation: .default)
                }

            case .deleteTagsDone(let tagSetID, let tagIDs, .success(let page)):
                return selectedTagsChanged(
                    &state,
                    page: page,
                    change: SelectedTagsChange(
                        tagSetID: tagSetID, tagIDs: tagIDs, source: .deleteTags, title: .myTagsDeleteTagsFailed
                    )
                )

            case .deleteTagsDone(_, _, .failure(let error)):
                state.selectedTagsRequest = nil
                return presentFailure(&state, .deleteTags, title: .myTagsDeleteTagsFailed, error: error)

            default:
                return .none
            }
        }
        .ifLet(\.$deleteTagsDialog, action: \.deleteTagsDialog)
    }

    /// The selected tags a move or a delete sent, and the control and title its alert shows with (J-3, J-4 of quick
    /// 261126-wzj).
    private struct SelectedTagsChange {
        let tagSetID: Int
        let tagIDs: [Int]
        let source: AlertSource
        let title: LocalizedStringResource
    }

    /// A move's or a delete's answer (J-5 of quick 261126-wzj), taken into the cache first: the tags left the set when
    /// the page gives no reason, shows the set they were sent from, and lists none of them (P-10). Select mode then
    /// ends (J-3, J-4) and `followUp` runs, a move's read of its target set (G-1); otherwise select mode and the
    /// selection stay and the alert shows on the control that sent them.
    private func selectedTagsChanged(
        _ state: inout State,
        page: MyTagsPage,
        change: SelectedTagsChange,
        followUp: Effect<Action> = .none
    ) -> Effect<Action> {
        state.selectedTagsRequest = nil
        take(page, into: &state)
        if let message = page.message {
            return presentAlert(&state, change.source, title: change.title, message: message)
        }
        guard page.tagSet.id == change.tagSetID,
              !page.tagSet.tags.contains(where: { change.tagIDs.contains($0.id) })
        else {
            // Neither gone nor a reason: as with a create whose answer lists no new set, all the app knows is that
            // the site did not do it.
            return presentAlert(&state, change.source, title: change.title, message: AppError.unknown.alertText)
        }
        endSelecting(&state)
        return followUp
    }

    /// Reads the set `tagSetID`'s page after a move into it took (G-1 of quick 261126-wzj), behind no loading view, in
    /// place of any such read still on its way, so the last move's answer wins. It has its own cancel id: a pull to
    /// refresh or a switch of set must not cancel it, nor it them.
    private func fetchMoveTarget(_ tagSetID: Int, host: GalleryHost) -> Effect<Action> {
        .run { send in
            let result = await Result.Swift::init { () async throws(AppError) in
                try await myTagsClient.fetchTagSet(host, tagSetID)
            }
            await send(.moveTargetFetched(result))
        }
        .cancellable(id: CancelID.moveTargetFetch, cancelInFlight: true)
    }

    /// Ends select mode with nothing selected (J-2 of quick 261126-wzj).
    func endSelecting(_ state: inout State) {
        state.isSelecting = false
        state.selectedTagIDs = []
    }
}
