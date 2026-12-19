public import AppComponents
public import AppModels
public import ComposableArchitecture
import CookieClient
import FavoritesClient
import HapticsClient
public import Sharing

/// Executes row, grid, and batch favorites mutations directly from gallery identity without loading
/// the gallery detail page, coordinating single-flight gating, `@Shared(.favoriteMarks)` updates,
/// diagnostic error toasts, and VoiceOver category picker presentation.
@Reducer
public struct GalleryFavoritesReducer: Sendable {
    public struct CategoryPickerRequest: Equatable, Hashable, Identifiable, Sendable {
        public let gallery: Gallery
        public let behavior: FavoriteCategoryPickerSheet.SelectionBehavior

        public var id: String { gallery.id }

        public init(gallery: Gallery, behavior: FavoriteCategoryPickerSheet.SelectionBehavior) {
            self.gallery = gallery
            self.behavior = behavior
        }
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
                        error: error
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

            case .presentErrorInfo(let errorInfo):
                state.destination = .errorInfo(errorInfo)
                return .none

            case .destination, .toast, .delegate:
                return .none
            }
        }
        .ifLet(\.$destination, action: \.destination)
        .ifLet(\.$toast, action: \.toast)
    }
}

extension GalleryFavoritesReducer.Destination.State: Equatable, Sendable {}
