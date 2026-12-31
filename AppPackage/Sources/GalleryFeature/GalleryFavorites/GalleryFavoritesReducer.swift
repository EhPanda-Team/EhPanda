public import AppComponents
public import AppModels
public import ComposableArchitecture
import CookieClient
import FavoritesClient
import HapticsClient
import Resources
public import Sharing

/// Executes row, grid, and batch favorites mutations directly from gallery identity without loading
/// the gallery detail page, coordinating single-flight gating, `@Shared(.favoriteMarks)` updates,
/// diagnostic error toasts, and VoiceOver category picker presentation.
@Reducer
public struct GalleryFavoritesReducer: Sendable {
    public struct CategoryPickerRequest: Equatable, Hashable, Identifiable, Sendable {
        /// The galleries the chosen category is for: one, or those of a selection.
        public let galleries: [Gallery]
        public let behavior: FavoriteCategoryPickerSheet.SelectionBehavior
        /// Whether a selection asked, from the bar, and not one gallery from its own actions.
        public let isForSelection: Bool

        public var id: String { galleries.map(\.id).joined(separator: ",") }

        public init(gallery: Gallery, behavior: FavoriteCategoryPickerSheet.SelectionBehavior) {
            galleries = [gallery]
            self.behavior = behavior
            isForSelection = false
        }

        public init(selection: [Gallery], behavior: FavoriteCategoryPickerSheet.SelectionBehavior) {
            galleries = selection
            self.behavior = behavior
            isForSelection = true
        }
    }

    public enum SelectionRequestKind: Equatable, Sendable {
        case move
        case remove
    }

    /// A request for a whole selection that is on its way: which one it is, and for which galleries.
    public struct SelectionRequest: Equatable, Sendable {
        public let kind: SelectionRequestKind
        public let gids: [String]

        public init(kind: SelectionRequestKind, gids: [String]) {
            self.kind = kind
            self.gids = gids
        }
    }

    public enum RemoveConfirmation: Equatable, Sendable {
        case confirm(gids: [String])
    }

    @Reducer
    public enum Destination {
        @ReducerCaseIgnored case errorInfo(ErrorInfo)
        @ReducerCaseIgnored case categoryPicker(CategoryPickerRequest)
    }

    @CasePathable
    public enum Delegate: Equatable, Sendable {
        case didAdd(gid: String, slot: Int)
        case didMove(gids: [String], slot: Int)
        case didRemove(gids: [String])
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        @SharedReader(.setting) public var setting: Setting
        @SharedReader(.user) public var user: User
        @Shared(.favoriteMarks) public var favoriteMarks: [String: FavoriteMark]
        public var inFlightGIDs = Set<String>()
        /// Set while the request for a selection runs; a page allows one at a time.
        public var selectionRequest: SelectionRequest?
        /// Asks before a selection is removed. Each page shows it at its own control.
        @Presents public var removeConfirmation: ConfirmationDialogState<RemoveConfirmation>?
        @Presents public var toast: AppAlertState<Never>?
        @Presents public var destination: Destination.State?

        public init() {}

        public func effectiveGallery(_ gallery: Gallery) -> Gallery {
            gallery.applying(favoriteMarks: favoriteMarks, user: user)
        }

        public static func reconcileFetchedGalleries(
            _ galleries: [Gallery],
            didLogin: Bool,
            marksUnfavorited: Bool = true,
            into favoriteMarks: Shared<[String: FavoriteMark]>
        ) {
            guard didLogin, !galleries.isEmpty else { return }
            favoriteMarks.withLock { marks in
                for gallery in galleries {
                    if let slot = gallery.favoriteTagIndex, (0...9).contains(slot) {
                        marks[gallery.gid] = .favorited(slot)
                    } else if marksUnfavorited, !gallery.isFavorite {
                        marks[gallery.gid] = .notFavorited
                    }
                }
            }
        }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case add(Gallery, slot: Int)
        case addDone(gid: String, slot: Int, Result<Void, AppError>)
        case move(gids: [String], slot: Int)
        case moveDone(gids: [String], slot: Int, Result<Void, AppError>)
        case remove(gids: [String])
        case removeDone(gids: [String], Result<Void, AppError>)
        case openCategoryPicker(Gallery)
        case categoryPickerSelected(Gallery, slot: Int)
        case openSelectionCategoryPicker([Gallery])
        case selectionCategoryPicked(gids: [String], slot: Int)
        case openRemoveConfirmation(gids: [String])
        case removeConfirmation(PresentationAction<RemoveConfirmation>)
        case addBatch([Gallery], slot: Int)
        case addBatchDone(added: [String], failed: [String], slot: Int, error: AppError?)
        case presentErrorInfo(ErrorInfo)
        case destination(PresentationAction<Destination.Action>)
        case toast(PresentationAction<Never>)
        case delegate(Delegate)
    }

    @Dependency(\.cookieClient) private var cookieClient
    @Dependency(\.favoritesClient) private var favoritesClient
    @Dependency(\.hapticsClient) private var hapticsClient

    public init() {}

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .binding:
                return .none

            case .add(let gallery, let slot):
                guard (0...9).contains(slot), !state.inFlightGIDs.contains(gallery.gid) else {
                    return .none
                }
                state.inFlightGIDs.insert(gallery.gid)
                let host = state.setting.galleryHost
                let gid = gallery.gid
                let token = gallery.token
                return .run { [host, gid, token] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await favoritesClient.addFavorite(host, gid, token, slot)
                    }
                    await send(.addDone(gid: gid, slot: slot, result))
                }

            case .addDone(let gid, let slot, let result):
                state.inFlightGIDs.remove(gid)
                switch result {
                case .success:
                    state.$favoriteMarks.withLock({ $0[gid] = .favorited(slot) })
                    return .merge(
                        .send(.delegate(.didAdd(gid: gid, slot: slot))),
                        .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.success) })
                    )
                case .failure(let error):
                    state.toast = .favoritesFailure(.add, gid: gid, error: error)
                    return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })
                }

            case .move(let gids, let slot):
                guard !gids.isEmpty, (0...9).contains(slot) else { return .none }
                let gidSet = Set(gids)
                guard state.inFlightGIDs.isDisjoint(with: gidSet) else { return .none }
                state.inFlightGIDs.formUnion(gidSet)
                let host = state.setting.galleryHost
                return .run { [host] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await favoritesClient.moveFavorites(host, gids, slot)
                    }
                    await send(.moveDone(gids: gids, slot: slot, result))
                }

            case .moveDone(let gids, let slot, let result):
                state.inFlightGIDs.subtract(gids)
                finishSelectionRequest(for: gids, state: &state)
                switch result {
                case .success:
                    state.$favoriteMarks.withLock { marks in
                        for gid in gids {
                            marks[gid] = .favorited(slot)
                        }
                    }
                    return .merge(
                        .send(.delegate(.didMove(gids: gids, slot: slot))),
                        .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.success) })
                    )
                case .failure(let error):
                    state.toast = .favoritesFailure(
                        .changeCategory,
                        gid: gids.joined(separator: ","),
                        error: error
                    )
                    return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })
                }

            case .remove(let gids):
                guard !gids.isEmpty else { return .none }
                let gidSet = Set(gids)
                guard state.inFlightGIDs.isDisjoint(with: gidSet) else { return .none }
                state.inFlightGIDs.formUnion(gidSet)
                let host = state.setting.galleryHost
                return .run { [host] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await favoritesClient.removeFavorites(host, gids)
                    }
                    await send(.removeDone(gids: gids, result))
                }

            case .removeDone(let gids, let result):
                state.inFlightGIDs.subtract(gids)
                finishSelectionRequest(for: gids, state: &state)
                switch result {
                case .success:
                    state.$favoriteMarks.withLock { marks in
                        for gid in gids {
                            marks[gid] = .notFavorited
                        }
                    }
                    return .merge(
                        .send(.delegate(.didRemove(gids: gids))),
                        .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.success) })
                    )
                case .failure(let error):
                    state.toast = .favoritesFailure(
                        .remove,
                        gid: gids.joined(separator: ","),
                        error: error,
                        galleryCount: gids.count
                    )
                    return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })
                }

            case .openCategoryPicker(let gallery):
                guard cookieClient.didLogin else { return .none }
                let effective = state.effectiveGallery(gallery)
                let behavior: FavoriteCategoryPickerSheet.SelectionBehavior = effective.isFavorite
                    ? .changeDisablingCurrent(effective.favoriteTagIndex)
                    : .add
                state.destination = .categoryPicker(.init(gallery: effective, behavior: behavior))
                return .none

            case .categoryPickerSelected(let gallery, let slot):
                let effective = state.effectiveGallery(gallery)
                state.destination = nil
                if effective.isFavorite {
                    guard effective.favoriteTagIndex != slot else { return .none }
                    return .send(.move(gids: [effective.gid], slot: slot))
                }
                return .send(.add(effective, slot: slot))

            case .openSelectionCategoryPicker(let galleries):
                guard cookieClient.didLogin, canStartSelectionRequest(for: galleries.map(\.gid), state: state) else {
                    return .none
                }
                let effective = galleries.map(state.effectiveGallery)
                state.destination = .categoryPicker(.init(
                    selection: effective,
                    behavior: .changeDisablingCurrent(Self.sharedSlot(of: effective))
                ))
                return .none

            case .selectionCategoryPicked(let gids, let slot):
                state.destination = nil
                guard (0...9).contains(slot), canStartSelectionRequest(for: gids, state: state) else {
                    return .none
                }
                state.selectionRequest = .init(kind: .move, gids: gids)
                return .send(.move(gids: gids, slot: slot))

            case .openRemoveConfirmation(let gids):
                guard cookieClient.didLogin, canStartSelectionRequest(for: gids, state: state) else {
                    return .none
                }
                state.removeConfirmation = Self.removeConfirmation(gids: gids)
                return .none

            case .removeConfirmation(.presented(.confirm(let gids))):
                guard canStartSelectionRequest(for: gids, state: state) else { return .none }
                state.selectionRequest = .init(kind: .remove, gids: gids)
                return .send(.remove(gids: gids))

            case .removeConfirmation:
                return .none

            case .addBatch(let galleries, let slot):
                guard (0...9).contains(slot) else { return .none }
                let targets = galleries.filter({ !state.inFlightGIDs.contains($0.gid) })
                guard !targets.isEmpty else { return .none }
                state.inFlightGIDs.formUnion(targets.map(\.gid))
                return addBatch(targets, slot: slot, host: state.setting.galleryHost)

            case .addBatchDone(let added, let failed, let slot, let error):
                state.inFlightGIDs.subtract(added + failed)
                state.$favoriteMarks.withLock { marks in
                    for gid in added {
                        marks[gid] = .favorited(slot)
                    }
                }
                if let error {
                    state.toast = .favoritesFailure(
                        .add,
                        gid: failed.joined(separator: ","),
                        error: error,
                        galleryCount: failed.count
                    )
                }
                let feedback: HapticNotification = error == nil ? .success : .error
                return .merge(
                    .merge(added.map({ .send(.delegate(.didAdd(gid: $0, slot: slot))) })),
                    .run(operation: { _ in await hapticsClient.generateNotificationFeedback(feedback) })
                )

            case .presentErrorInfo(let errorInfo):
                state.destination = .errorInfo(errorInfo)
                return .none

            case .destination, .toast, .delegate:
                return .none
            }
        }
        .ifLet(\.$destination, action: \.destination)
        .ifLet(\.$removeConfirmation, action: \.removeConfirmation)
        .ifLet(\.$toast, action: \.toast)
    }

    private func canStartSelectionRequest(for gids: [String], state: State) -> Bool {
        !gids.isEmpty && state.selectionRequest == nil && state.inFlightGIDs.isDisjoint(with: gids)
    }

    private func finishSelectionRequest(for gids: [String], state: inout State) {
        if state.selectionRequest?.gids == gids {
            state.selectionRequest = nil
        }
    }

    /// The category every one of the galleries is in, which the picker checks and disables; `nil` when they differ.
    private static func sharedSlot(of galleries: [Gallery]) -> Int? {
        let slots = Set(galleries.map(\.favoriteTagIndex))
        return slots.count == 1 ? slots.first.flatMap({ $0 }) : nil
    }

    /// States the number of galleries in its title, message and action.
    private static func removeConfirmation(gids: [String]) -> ConfirmationDialogState<RemoveConfirmation> {
        let count = gids.count
        return ConfirmationDialogState(titleVisibility: .visible) {
            TextState(localized: .RLocalizable.favoritesRemoveConfirmationTitle(count: count))
        } actions: {
            ButtonState(role: .destructive, action: .confirm(gids: gids)) {
                TextState(localized: .RLocalizable.favoritesRemoveConfirmationAction(count: count))
            }
        } message: {
            TextState(localized: .RLocalizable.favoritesRemoveConfirmationMessage(count: count))
        }
    }

    /// Adds each gallery with a request of its own, as the single add does, and reports once for all of them.
    private func addBatch(_ galleries: [Gallery], slot: Int, host: GalleryHost) -> Effect<Action> {
        .run { send in
            let errors = await withTaskGroup(of: (gid: String, error: AppError?).self) { group in
                for gallery in galleries {
                    group.addTask { [favoritesClient, gid = gallery.gid, token = gallery.token] in
                        let result = await Result.Swift::init { () async throws(AppError) in
                            try await favoritesClient.addFavorite(host, gid, token, slot)
                        }
                        switch result {
                        case .success:
                            return (gid: gid, error: nil)
                        case .failure(let error):
                            return (gid: gid, error: error)
                        }
                    }
                }
                return await group.reduce(into: [String: AppError]()) { errors, outcome in
                    errors[outcome.gid] = outcome.error
                }
            }
            let gids = galleries.map(\.gid)
            let failed = gids.filter({ errors[$0] != nil })
            await send(.addBatchDone(
                added: gids.filter({ errors[$0] == nil }),
                failed: failed,
                slot: slot,
                error: failed.first.flatMap({ errors[$0] })
            ))
        }
    }
}

extension GalleryFavoritesReducer.Destination.State: Equatable, Sendable {}
