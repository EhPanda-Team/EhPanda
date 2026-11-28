public import AppComponents
public import AppModels
import AppTools
public import ComposableArchitecture
import CookieClient
public import Foundation
public import MyTagEditor
import MyTagsClient
import Resources
public import SwiftUI

/// The native My Tags page (port of PR 462 item 10, design approved 2026-11-22).
///
/// It reads every tag set when presented, on Retry, when the site's page in the web view closes and after a sign-in,
/// and the chosen set's page when the picker changes it or on pull to refresh. Enabled and the default colour go to
/// the site as they change, the colour after a second without another change, so a drag in the system picker sends
/// one request; a refusal or a failure puts the set back as the site has it and shows the alert. A row opens Edit
/// Tag, Add Tag the same form empty, and a swipe removes the tag at once. Every write takes the page the site
/// answered with into the cached My Tags. The edit API's credentials of the last page read stay in this state and are
/// never persisted.
///
/// A tag row's context menu shows the tag's galleries, Detail Search for its `namespace:"tag$"` search pushed on the
/// Settings stack, and edits or removes the tag as a tap and the swipe do (J-1 of quick 261126-wzj).
///
/// New Tag Set asks for a name in an alert, then has the site create the set from the form of the set shown; the
/// page then chooses the new set and reads it, and a refusal or a failure shows the alert on the row (quick
/// 261126-pfh).
///
/// Delete Tag Set shows while the shown set's page offers deleting it, and stays, disabled, while its own failure
/// alert is up. It asks in a confirmation, then has the site delete the set; the page then chooses the site's first
/// set and shows it, and a refusal or a failure shows the alert on the row (quick 261126-udx).
///
/// Rename Tag Set asks for the new name in an alert that starts with the set's name, then has the site rename the set
/// from its own form; the picker shows the new name at once, and a refusal or a failure puts the old name back and
/// shows the alert on the row (quick 261126-wzf).
///
/// Select, in the toolbar while the set has tags, and the context menu's Select start select mode (J-2 of quick
/// 261126-wzj): List selection in edit mode, the tag set section disabled, Select All or Deselect All and Done in the
/// bar. It ends with Done and wherever the list ends (P-8).
///
/// Move sends the selected tags to another set from its menu, each set listed with its tag count (J-3 of quick
/// 261126-wzj); select mode ends when the site's answer shows them gone (J-5), and the target set's page is then read
/// into the cache in the background, a failed read changing nothing (G-1).
///
/// A read or a write the site answers as signed out shows Log In, as the page does signed out, instead of the error or
/// an alert; so does Edit Tag's, beneath its sheet. A sign-in then reads every set again (W-5 of quick 261126-wzf).
@Reducer
public struct MyTagsFeature: Sendable {
    @Reducer
    public enum Destination {
        case editor(MyTagEditorFeature)
        /// The site's own My Tags page, the fallback when this page cannot read it.
        @ReducerCaseIgnored
        case browser(URL)
    }

    /// A control whose request failed, so the alert shows on it.
    public enum AlertSource: Equatable, Sendable {
        case enabled
        case defaultColor
        case tag(Int)
        /// The New Tag Set row, whose create was refused or failed.
        case newTagSet
        /// The Rename Tag Set row, whose rename was refused or failed.
        case renameTagSet
        /// The Delete Tag Set row, whose delete was refused or failed.
        case deleteTagSet
        /// Move, whose move was refused or failed (J-3 of quick 261126-wzj).
        case moveTags
    }

    /// The New Tag Set alert's action besides Cancel.
    public enum NewTagSetAlert: Equatable, Sendable {
        case create
    }

    /// The Rename Tag Set alert's action besides Cancel; it names the set it was opened for, as the delete's
    /// confirmation does (W-1 of quick 261126-wzf).
    public enum RenameTagSetAlert: Equatable, Sendable {
        case rename(tagSetID: Int)
    }

    /// The Delete Tag Set confirmation's action besides Cancel; it names the set it was opened for (U-3).
    public enum DeleteTagSetDialog: Equatable, Sendable {
        case delete(tagSetID: Int)
    }

    @CasePathable
    public enum Delegate: Equatable, Sendable {
        case pushLogin
        /// Show Galleries asks for Detail Search with the tag's search, which Settings pushes on its stack (J-1 of
        /// quick 261126-wzj).
        case showGalleries(keyword: String)
    }

    private enum CancelID {
        case fetch
        case observeLogin
        case updateTagSet
        case moveTargetFetch
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        @Shared(.user) public var user: User
        @SharedReader(.setting) public var setting: Setting
        @Presents public var destination: Destination.State?
        @Presents public var alert: AppAlertState<Never>?
        @Presents public var toast: AppAlertState<Never>?
        /// The alert that names a new tag set (N-2 of quick 261126-pfh).
        @Presents public var newTagSetAlert: AppAlertState<NewTagSetAlert>?
        /// The alert that renames the shown tag set (W-1 of quick 261126-wzf).
        @Presents public var renameTagSetAlert: AppAlertState<RenameTagSetAlert>?
        /// The confirmation that deletes the shown tag set (U-3 of quick 261126-udx).
        @Presents public var deleteTagSetDialog: ConfirmationDialogState<DeleteTagSetDialog>?
        public var alertSource: AlertSource?
        public var loadingState: LoadingState = .idle
        /// The edit API's credentials of the last page read; in memory only.
        public var apiuid: Int?
        public var apikey: String?
        /// The tag set as the site last had it while an Enabled or colour change is on its way.
        public var confirmedTagSet: MyTagSet?
        /// The name typed into the New Tag Set alert; emptied each time the alert opens.
        public var newTagSetName = ""
        /// The name typed into the Rename Tag Set alert; the set's own name each time the alert opens (W-1 of quick
        /// 261126-wzf).
        public var renameTagSetName = ""
        /// A create, a rename or a delete of a tag set is on its way (U-4 of quick 261126-udx): New Tag Set, Rename Tag
        /// Set and Delete Tag Set are disabled, and another create, rename or delete is refused, until the site
        /// answers, one such request at a time (W-1 of quick 261126-wzf). One flag serves all three: a delete
        /// answered while a create is on its way would confuse the create's search for its new id, a create answered
        /// while a delete is on its way would confuse the delete's check that its set is gone, and either answered
        /// while a rename is on its way could move or take away the set the rename's answer is read for.
        public var isChangingTagSets = false
        /// Select mode (J-2 of quick 261126-wzj): the tags section's rows show selection circles and toggle on a tap,
        /// the tag set section is disabled, and the bars show Select All or Deselect All, Done, Move and Delete.
        public var isSelecting = false
        /// The selected tags in select mode; only ids of the shown set's tags, since every page taken into the cache
        /// drops the ones it no longer lists (P-8 of quick 261126-wzj).
        public var selectedTagIDs: Set<Int> = []
        /// A move or a delete of the selected tags is on its way (J-6 of quick 261126-wzj): Move, Delete, Select All,
        /// Deselect All and Done are disabled, and the reducer refuses each, until the site answers, one such request
        /// at a time. Select mode and the selection stay meanwhile, so the failure alert has its control to show on
        /// (J-3, J-4).
        public var isChangingSelectedTags = false

        public init() {}

        public var selectedTagSet: MyTagSet? { user.myTags?.selectedTagSet }
        public var selectedTagSetID: Int { selectedTagSet?.id ?? 1 }
        public var isTagSetEnabled: Bool { selectedTagSet?.isEnabled ?? false }
        public var tagSetColor: SiteColor? { selectedTagSet?.color }
        public var tagSetWellColor: Color { selectedTagSet?.color?.color ?? .clear }
        /// Whether the shown set's page offers deleting it (U-1 of quick 261126-udx), which Delete Tag Set needs to be
        /// shown and enabled; a set read back from storage, with no page of it read since, offers nothing.
        public var canDeleteTagSet: Bool { selectedTagSet?.isDeletable ?? false }
        /// Delete Tag Set shows while the shown set is offered, and also while its own failure alert is up (U-2a of
        /// quick 261126-udx): the alert is anchored on the row, so an answer that withdraws the offer must not take
        /// the row, and the refusal with it, away before the alert is dismissed. Shown that way it is disabled.
        public var showsDeleteTagSetRow: Bool {
            canDeleteTagSet || (alertSource == .deleteTagSet && alert != nil)
        }
        /// The site's page the browser sheet shows; get-only, so the sheet binds through `browserChanged`.
        public var browserURL: URL? { destination?.browser }
        /// The site answered a read or a write as signed out (W-5 of quick 261126-wzf): the page shows Log In, as it
        /// does signed out, until a read after a sign-in succeeds, since every read starts by loading.
        public var isSessionExpired: Bool { loadingState == .failed(.loginRequired) }
        /// What Move and Delete send, in the page's order (J-3, J-4 of quick 261126-wzj).
        public var selectedTags: [MyTag] {
            selectedTagSet?.tags.filter({ selectedTagIDs.contains($0.id) }) ?? []
        }
        /// Every tag of the shown set is selected, so the leading item reads Deselect All (J-2).
        public var areAllTagsSelected: Bool {
            guard let tags = selectedTagSet?.tags, !tags.isEmpty else { return false }
            return selectedTagIDs.count == tags.count
        }
        /// The sets the Move menu lists, each with its tag count (J-3, J-0 of quick 261126-wzj).
        public var moveTargets: [MyTagSet] {
            user.myTags?.tagSets.filter({ $0.id != selectedTagSetID }) ?? []
        }
        /// Move needs select mode, a selection, another set and no move or delete on its way (J-3, J-6).
        public var canMoveTags: Bool {
            isSelecting && !selectedTagIDs.isEmpty && !moveTargets.isEmpty && !isChangingSelectedTags
        }
        /// Select needs tags, and no tag set create, rename or delete on its way, whose answer can switch the shown
        /// set (P-9 of quick 261126-wzj).
        public var canStartSelecting: Bool {
            !isChangingTagSets && selectedTagSet?.tags.isEmpty == false
        }
    }

    public enum Action {
        case destination(PresentationAction<Destination.Action>)
        case alert(PresentationAction<Never>)
        case toast(PresentationAction<Never>)
        case newTagSetAlert(PresentationAction<NewTagSetAlert>)
        case renameTagSetAlert(PresentationAction<RenameTagSetAlert>)
        case deleteTagSetDialog(PresentationAction<DeleteTagSetDialog>)
        case delegate(Delegate)
        /// Sent when the page is presented.
        case onPresented
        case loginSucceeded
        case fetchMyTags
        case fetchMyTagsDone(Result<MyTagsResponse, AppError>)
        case tagSetSelected(Int)
        case refresh
        case fetchTagSetDone(Result<MyTagsPage, AppError>)
        case enabledChanged(Bool)
        case defaultColorChanged(SiteColor?)
        case defaultWellColorChanged(Color)
        case updateTagSetDone(AlertSource, Result<MyTagsPage, AppError>)
        case addTagTapped
        case tagTapped(MyTag)
        case showGalleriesTapped(MyTag)
        case removeTapped(MyTag)
        case removeTagDone(tagID: Int, result: Result<MyTagsPage, AppError>)
        case newTagSetTapped
        case newTagSetNameChanged(String)
        case createTagSetDone(knownTagSetIDs: [Int], result: Result<MyTagsPage, AppError>)
        case renameTagSetTapped
        case renameTagSetNameChanged(String)
        case renameTagSetDone(tagSetID: Int, oldName: String, newName: String, result: Result<MyTagsPage, AppError>)
        case deleteTagSetTapped
        case deleteTagSetDone(tagSetID: Int, result: Result<MyTagsPage, AppError>)
        case selectTapped
        case selectTagTapped(MyTag)
        case tagSelectionChanged(Set<Int>)
        case selectAllTapped
        case deselectAllTapped
        case selectDoneTapped
        case moveTagsTapped(toTagSetID: Int)
        case moveTagsDone(
            tagSetID: Int,
            targetTagSetID: Int,
            tagIDs: [Int],
            result: Result<MyTagsPage, AppError>
        )
        case moveTargetFetched(Result<MyTagsPage, AppError>)
        case openInBrowserTapped
        case browserChanged(URL?)
    }

    @Dependency(\.continuousClock) private var clock
    @Dependency(\.cookieClient) private var cookieClient
    @Dependency(\.myTagsClient) private var myTagsClient

    public init() {}

    public var body: some Reducer<State, Action> {
        Reduce { state, action in
            switch action {
            case .alert, .toast, .delegate, .newTagSetAlert(.dismiss), .renameTagSetAlert(.dismiss),
                 .deleteTagSetDialog(.dismiss):
                return .none

            case .onPresented:
                // Subscribe before returning the effect so a login during presentation is not missed.
                let changes = cookieClient.cookiesDidChange()
                let initiallyLoggedIn = cookieClient.didLogin
                let observeLogin: Effect<Action> = .run { send in
                    var wasLoggedIn = initiallyLoggedIn
                    for await _ in changes {
                        let isLoggedIn = cookieClient.didLogin
                        if !wasLoggedIn && isLoggedIn {
                            await send(.loginSucceeded)
                        }
                        wasLoggedIn = isLoggedIn
                    }
                }
                .cancellable(id: CancelID.observeLogin, cancelInFlight: true)
                guard initiallyLoggedIn else { return observeLogin }
                return .merge(observeLogin, .send(.fetchMyTags))

            case .loginSucceeded:
                return .send(.fetchMyTags)

            case .fetchMyTags:
                // Every set is read again behind the loading view, so select mode ends (P-8 of quick 261126-wzj).
                endSelecting(&state)
                state.loadingState = .loading
                let host = state.setting.galleryHost
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await myTagsClient.fetchMyTags(host)
                    }
                    await send(.fetchMyTagsDone(result))
                }
                .cancellable(id: CancelID.fetch, cancelInFlight: true)

            case .fetchMyTagsDone(.success(let response)):
                state.loadingState = .idle
                state.apiuid = response.apiuid
                state.apikey = response.apikey
                state.$user.withLock({ $0.myTags = response.myTags.selecting($0.myTags?.selectedTagSetID) })
                return .none

            // A read answered as signed out fails as `loginRequired`, which shows Log In (`isSessionExpired`).
            case .fetchMyTagsDone(.failure(let error)), .fetchTagSetDone(.failure(let error)):
                endSelecting(&state)
                state.loadingState = .failed(error)
                return .none

            // The choice is kept with the cache, so Add to My Tags adds to the set last chosen here.
            case .tagSetSelected(let tagSetID):
                guard tagSetID != state.selectedTagSetID else { return .none }
                state.$user.withLock({ $0.myTags = $0.myTags?.selecting(tagSetID) })
                state.loadingState = .loading
                return fetchTagSet(state.selectedTagSetID, host: state.setting.galleryHost)

            case .refresh:
                return fetchTagSet(state.selectedTagSetID, host: state.setting.galleryHost)

            case .fetchTagSetDone(.success(let page)):
                state.loadingState = .idle
                take(page, into: &state)
                return .none

            case .enabledChanged(let isEnabled):
                return changeTagSet(&state, source: .enabled, waits: false) { $0.isEnabled = isEnabled }

            case .defaultColorChanged(let color):
                return changeTagSet(&state, source: .defaultColor, waits: true) { $0.color = color }

            case .defaultWellColorChanged(let color):
                return changeTagSet(&state, source: .defaultColor, waits: true) { $0.color = SiteColor(color) }

            // The page the site answered with is the set as it now is, so it also puts back a change it refused.
            case .updateTagSetDone(let source, .success(let page)):
                state.confirmedTagSet = nil
                take(page, into: &state)
                guard let message = page.message else { return .none }
                return presentAlert(&state, source, title: .RLocalizable.myTagsSaveFailed, message: message)

            case .updateTagSetDone(let source, .failure(let error)):
                if let confirmed = state.confirmedTagSet {
                    state.$user.withLock({ $0.myTags = $0.myTags?.updating(confirmed) })
                }
                state.confirmedTagSet = nil
                return presentFailure(&state, source, title: .RLocalizable.myTagsSaveFailed, error: error)

            case .addTagTapped:
                guard let tagSet = state.selectedTagSet else { return .none }
                state.destination = .editor(MyTagEditorFeature.State(tagSet: tagSet))
                return .none

            case .tagTapped(let tag):
                guard let tagSet = state.selectedTagSet, let apiuid = state.apiuid, let apikey = state.apikey
                else { return .none }
                state.destination = .editor(
                    MyTagEditorFeature.State(editing: tag, tagSet: tagSet, apiuid: apiuid, apikey: apikey)
                )
                return .none

            // The search a tap on the tag in Detail makes (J-1 of quick 261126-wzj).
            case .showGalleriesTapped(let tag):
                return .send(.delegate(.showGalleries(keyword: tag.searchKeyword)))

            // The swipe's Remove and the context menu's, at once (D-05; J-1 of quick 261126-wzj).
            case .removeTapped(let tag):
                guard let tagSetID = state.selectedTagSet?.id else { return .none }
                let host = state.setting.galleryHost
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await myTagsClient.removeTags(host, [tag.id], tagSetID)
                    }
                    // The row leaves with the list's animation.
                    await send(.removeTagDone(tagID: tag.id, result: result), animation: .default)
                }

            case .removeTagDone(let tagID, .success(let page)):
                take(page, into: &state)
                guard let message = page.message else { return .none }
                return presentAlert(&state, .tag(tagID), title: .RLocalizable.myTagsRemoveFailed, message: message)

            case .removeTagDone(let tagID, .failure(let error)):
                return presentFailure(&state, .tag(tagID), title: .RLocalizable.myTagsRemoveFailed, error: error)

            // The name starts empty each time (N-2); Create waits for one (N-3).
            case .newTagSetTapped:
                state.newTagSetName = ""
                state.newTagSetAlert = AppAlertState(
                    title: {
                        TextState(localized: .myTagsNewTagSetTitle)
                    },
                    textField: AppAlertTextFieldState(
                        placeholder: TextState(localized: .myTagsNewTagSetName),
                        requiresText: true
                    ),
                    actions: {
                        ButtonState(action: .create) {
                            TextState(localized: .myTagsNewTagSetCreate)
                        }
                        ButtonState(role: .cancel) {
                            TextState(localized: .RLocalizable.cancel)
                        }
                    },
                    message: {
                        TextState(localized: .myTagsNewTagSetMessage)
                    }
                )
                return .none

            case .newTagSetNameChanged(let name):
                state.newTagSetName = name
                return .none

            // A blank name is refused here too, though Create waits for one (N-3), and so is a create while a create
            // or a delete is on its way (U-4 of quick 261126-udx): a create is not safe to send twice
            // (`CreateMyTagSetRequest`). The sets the cache has now are the ones the site's answer is read against
            // (N-5).
            case .newTagSetAlert(.presented(.create)):
                let name = state.newTagSetName.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !name.isEmpty, !state.isChangingTagSets, let shownTagSet = state.selectedTagSet
                else { return .none }
                state.isChangingTagSets = true
                let knownTagSetIDs = state.user.myTags?.tagSets.map(\.id) ?? []
                let host = state.setting.galleryHost
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await myTagsClient.createTagSet(host, name, shownTagSet)
                    }
                    await send(.createTagSetDone(knownTagSetIDs: knownTagSetIDs, result: result))
                }

            // The new set is the one id the answer's picker lists that the cache lacked before the post (N-5). It is
            // chosen, kept with the cache as a choice in the picker is, and read, so the loading view shows until its
            // page arrives with the name, Enabled and colour the site gave it; that read puts it in the picker (N-6).
            // A reason on the page, or no new id, fails the create. More than one new id means a set was also made
            // elsewhere meanwhile: none is chosen, and every set is read again so each shows with its name.
            case .createTagSetDone(let knownTagSetIDs, .success(let page)):
                state.isChangingTagSets = false
                take(page, into: &state)
                if let message = page.message {
                    return presentAlert(&state, .newTagSet, title: .myTagsCreateTagSetFailed, message: message)
                }
                let newTagSetIDs = page.tagSetIDs.filter({ !knownTagSetIDs.contains($0) })
                guard let newTagSetID = newTagSetIDs.first else {
                    // Neither the new set nor a reason: the page was read (no parse failure), so all the app knows
                    // is that the set is not there.
                    return presentAlert(
                        &state, .newTagSet, title: .myTagsCreateTagSetFailed, message: AppError.unknown.alertText
                    )
                }
                guard newTagSetIDs.count == 1 else { return .send(.fetchMyTags) }
                state.$user.withLock({ $0.myTags = $0.myTags?.selecting(newTagSetID) })
                state.loadingState = .loading
                return fetchTagSet(newTagSetID, host: state.setting.galleryHost)

            case .createTagSetDone(_, .failure(let error)):
                state.isChangingTagSets = false
                return presentFailure(&state, .newTagSet, title: .myTagsCreateTagSetFailed, error: error)

            // The alert names the set it was opened for, the one the page shows, and starts with its name, which
            // Rename waits to see changed (W-1).
            case .renameTagSetTapped:
                guard let tagSet = state.selectedTagSet else { return .none }
                state.renameTagSetName = tagSet.name
                state.renameTagSetAlert = AppAlertState(
                    title: {
                        TextState(localized: .myTagsRenameTagSetTitle)
                    },
                    textField: AppAlertTextFieldState(
                        placeholder: TextState(localized: .myTagsNewTagSetName),
                        requiresText: true,
                        editedValue: tagSet.name
                    ),
                    actions: {
                        ButtonState(action: .rename(tagSetID: tagSet.id)) {
                            TextState(localized: .myTagsRename)
                        }
                        ButtonState(role: .cancel) {
                            TextState(localized: .RLocalizable.cancel)
                        }
                    },
                    message: {
                        TextState(localized: .myTagsRenameTagSetMessage)
                    }
                )
                return .none

            case .renameTagSetNameChanged(let name):
                state.renameTagSetName = name
                return .none

            // Only the set the alert names is renamed, while it is still the one shown, to a name neither blank nor its
            // own, though Rename waits for one (W-1), and not while a create, a rename or a delete is on its way (U-4).
            // The picker shows the new name at once (W-3); the form is the set's own.
            case .renameTagSetAlert(.presented(.rename(let tagSetID))):
                let name = state.renameTagSetName.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !state.isChangingTagSets, let tagSet = state.selectedTagSet, tagSet.id == tagSetID,
                      !name.isEmpty, name != tagSet.name
                else { return .none }
                state.isChangingTagSets = true
                state.$user.withLock({ $0.myTags = $0.myTags?.renaming(tagSetID, to: name) })
                let host = state.setting.galleryHost
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await myTagsClient.renameTagSet(host, name, tagSet)
                    }
                    await send(
                        .renameTagSetDone(tagSetID: tagSetID, oldName: tagSet.name, newName: name, result: result)
                    )
                }

            // The answer is taken into the cache, so the picker shows the name the site has (W-3). The rename took
            // when the page gives no reason and shows the set under its new name; a reason, or another name, fails
            // it. A page that shows another set says nothing of this one's name, so the old name returns.
            case .renameTagSetDone(let tagSetID, let oldName, let newName, .success(let page)):
                state.isChangingTagSets = false
                take(page, into: &state)
                guard page.tagSet.id == tagSetID else {
                    state.$user.withLock({ $0.myTags = $0.myTags?.renaming(tagSetID, to: oldName) })
                    return presentAlert(
                        &state,
                        .renameTagSet,
                        title: .myTagsRenameFailed,
                        message: page.message ?? AppError.unknown.alertText
                    )
                }
                if let message = page.message {
                    return presentAlert(&state, .renameTagSet, title: .myTagsRenameFailed, message: message)
                }
                guard page.tagSet.name == newName else {
                    // Neither the new name nor a reason: as with a create whose answer lists no new set, all the app
                    // knows is that the site did not do it.
                    return presentAlert(
                        &state, .renameTagSet, title: .myTagsRenameFailed, message: AppError.unknown.alertText
                    )
                }
                return .none

            case .renameTagSetDone(let tagSetID, let oldName, _, .failure(let error)):
                state.isChangingTagSets = false
                state.$user.withLock({ $0.myTags = $0.myTags?.renaming(tagSetID, to: oldName) })
                return presentFailure(&state, .renameTagSet, title: .myTagsRenameFailed, error: error)

            // The confirmation names the set it was opened for, the one the page shows (U-3).
            case .deleteTagSetTapped:
                guard let tagSet = state.selectedTagSet else { return .none }
                state.deleteTagSetDialog = ConfirmationDialogState(titleVisibility: .hidden) {
                    TextState(localized: .RLocalizable.delete)
                } actions: {
                    ButtonState(role: .destructive, action: .delete(tagSetID: tagSet.id)) {
                        TextState(localized: .RLocalizable.delete)
                    }
                    ButtonState(role: .cancel) {
                        TextState(localized: .RLocalizable.cancel)
                    }
                } message: {
                    TextState(localized: .myTagsDeleteTagSetMessage)
                }
                return .none

            // Only the set the confirmation names is deleted, while it is still the one shown and its page still
            // offers it, and not while a create or a delete is on its way (U-4). The form is the shown set's own.
            case .deleteTagSetDialog(.presented(.delete(let tagSetID))):
                guard !state.isChangingTagSets, let tagSet = state.selectedTagSet,
                      tagSet.id == tagSetID, tagSet.isDeletable
                else { return .none }
                state.isChangingTagSets = true
                let host = state.setting.galleryHost
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await myTagsClient.deleteTagSet(host, tagSet)
                    }
                    await send(.deleteTagSetDone(tagSetID: tagSetID, result: result))
                }

            // The answer is taken into the cache, so a set the site dropped leaves the picker (U-6). The delete took
            // when the page gives no reason and its picker no longer lists the set: the page then chooses the site's
            // first set, kept with the cache as a choice in the picker is, and shows it, from the answer when that is
            // the set it shows, else through a read with the loading view. A reason, or the set still listed, fails
            // the delete and keeps the choice.
            case .deleteTagSetDone(let tagSetID, .success(let page)):
                state.isChangingTagSets = false
                take(page, into: &state)
                if let message = page.message {
                    return presentAlert(&state, .deleteTagSet, title: .myTagsDeleteTagSetFailed, message: message)
                }
                guard !page.tagSetIDs.contains(tagSetID) else {
                    // Neither gone nor a reason: as with a create whose answer lists no new set, all the app knows
                    // is that the site did not do it.
                    return presentAlert(
                        &state, .deleteTagSet, title: .myTagsDeleteTagSetFailed, message: AppError.unknown.alertText
                    )
                }
                // The picker always lists the page's own set, so the fallback names the set the answer shows.
                let firstTagSetID = page.tagSetIDs.first ?? page.tagSet.id
                state.$user.withLock({ $0.myTags = $0.myTags?.selecting(firstTagSetID) })
                guard firstTagSetID != page.tagSet.id else { return .none }
                state.loadingState = .loading
                return fetchTagSet(firstTagSetID, host: state.setting.galleryHost)

            case .deleteTagSetDone(_, .failure(let error)):
                state.isChangingTagSets = false
                return presentFailure(&state, .deleteTagSet, title: .myTagsDeleteTagSetFailed, error: error)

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

            // The list's selection, kept to the shown set's tags (P-8).
            case .tagSelectionChanged(let tagIDs):
                guard state.isSelecting else { return .none }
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
                state.isChangingSelectedTags = true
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
                state.isChangingSelectedTags = false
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

            case .destination(.presented(.editor(.delegate(.removed)))):
                state.toast = .success(caption: .RLocalizable.myTagsRemoved)
                return .none

            // Edit Tag keeps its alert, and the page beneath shows Log In (W-5 of quick 261126-wzf).
            case .destination(.presented(.editor(.delegate(.signedOut)))):
                state.loadingState = .failed(.loginRequired)
                return .none

            case .openInBrowserTapped:
                state.destination = .browser(Defaults.URL.myTags(host: state.setting.galleryHost))
                return .none

            // The browser is a state-only destination, so closing it arrives here as nil rather than as a dismiss.
            // Closing the site's page reads My Tags again: the tags may have changed there.
            case .browserChanged(let url):
                guard url == nil, state.destination?.is(\.browser) == true else { return .none }
                state.destination = nil
                return .send(.fetchMyTags)

            case .destination:
                return .none
            }
        }
        .ifLet(\.$destination, action: \.destination)
        .ifLet(\.$alert, action: \.alert)
        .ifLet(\.$toast, action: \.toast)
        .ifLet(\.$newTagSetAlert, action: \.newTagSetAlert)
        .ifLet(\.$renameTagSetAlert, action: \.renameTagSetAlert)
        .ifLet(\.$deleteTagSetDialog, action: \.deleteTagSetDialog)
    }

    /// Reads the set `tagSetID`'s page on `host`, in place of any read still on its way. It takes the id rather than
    /// reading the state's: right after a create, the new set is chosen but not yet in the cache, so the state's
    /// `selectedTagSetID` still names the first set.
    private func fetchTagSet(_ tagSetID: Int, host: GalleryHost) -> Effect<Action> {
        .run { send in
            let result = await Result.Swift::init { () async throws(AppError) in
                try await myTagsClient.fetchTagSet(host, tagSetID)
            }
            await send(.fetchTagSetDone(result))
        }
        .cancellable(id: CancelID.fetch, cancelInFlight: true)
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
        state.isChangingSelectedTags = false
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

    /// Takes a page the site served into the cache, with its credentials.
    private func take(_ page: MyTagsPage, into state: inout State) {
        state.apiuid = page.apiuid
        state.apikey = page.apikey
        state.$user.withLock({ $0.myTags = $0.myTags?.applying(page) })
        // The selection names rows the page shows: a tag the answer no longer lists leaves it (P-8 of quick
        // 261126-wzj).
        state.selectedTagIDs.formIntersection(state.selectedTagSet?.tags.map(\.id) ?? [])
    }

    /// Ends select mode with nothing selected (J-2 of quick 261126-wzj).
    private func endSelecting(_ state: inout State) {
        state.isSelecting = false
        state.selectedTagIDs = []
    }

    /// Puts the change into the cache at once, then sends the set as it now is; with `waits`, a second without another
    /// change first.
    private func changeTagSet(
        _ state: inout State,
        source: AlertSource,
        waits: Bool,
        change: (inout MyTagSet) -> Void
    ) -> Effect<Action> {
        guard var tagSet = state.selectedTagSet else { return .none }
        if state.confirmedTagSet == nil {
            state.confirmedTagSet = tagSet
        }
        change(&tagSet)
        state.$user.withLock({ $0.myTags = $0.myTags?.updating(tagSet) })
        let host = state.setting.galleryHost
        return .run { [tagSet] send in
            if waits {
                try await clock.sleep(for: .seconds(1))
            }
            let result = await Result.Swift::init { () async throws(AppError) in
                try await myTagsClient.updateTagSet(host, tagSet.id, tagSet.isEnabled, tagSet.color)
            }
            await send(.updateTagSetDone(source, result))
        }
        .cancellable(id: CancelID.updateTagSet, cancelInFlight: true)
    }

    /// A write's failure: an answer as signed out shows Log In instead of an alert (W-5 of quick 261126-wzf); any other
    /// failure shows the alert on the control that sent it.
    private func presentFailure(
        _ state: inout State,
        _ source: AlertSource,
        title: LocalizedStringResource,
        error: AppError
    ) -> Effect<Action> {
        guard error != .loginRequired else {
            endSelecting(&state)
            state.loadingState = .failed(.loginRequired)
            return .none
        }
        return presentAlert(&state, source, title: title, message: error.alertText)
    }

    private func presentAlert(
        _ state: inout State,
        _ source: AlertSource,
        title: LocalizedStringResource,
        message: String
    ) -> Effect<Action> {
        state.alertSource = source
        state.alert = .failure(title: title, message: message)
        return .none
    }
}

extension MyTagsFeature.Destination.State: Equatable, Sendable {}
