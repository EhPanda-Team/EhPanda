public import AppTools
public import ComposableArchitecture
import ReadingFeature

/// A modal gallery owns the detail root and every subsequent gallery drill-down.
@Reducer
public struct GallerySheetReducer {
    @ObservableState
    public struct State: Equatable {
        public var gallery: GalleryReducer.State
        public var path = StackState<GalleryPath.State>()

        public init(gallery: GalleryReducer.State) {
            self.gallery = gallery
        }

        /// Whether any tag/uploader/similar search screen sits in the sheet's navigation stack (DETAIL-06, D-11).
        public var containsSearch: Bool {
            path.contains(where: { $0.is(\.gallerySearch) })
        }

        public var heroOrigin: GalleryHeroID? {
            gallery.heroOrigin
        }

        public var readingFlushAction: Action? {
            if let (id, action) = path.topReadingFlush {
                return .path(.element(id: id, action: action))
            }
            guard path.isEmpty, gallery.destination?.reading != nil else { return nil }
            return .gallery(.destination(.presented(.reading(.flushReadingProgress))))
        }
    }

    @CasePathable
    public enum Delegate: Equatable, Sendable {
        case openLogin
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case delegate(Delegate)
        case onPresented
        case gallery(GalleryReducer.Action)
        case path(StackActionOf<GalleryPath>)
    }

    public init() {}

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Scope(\.gallery, action: \.gallery, GalleryReducer.init)
        Reduce { state, action in
            switch action {
            case .onPresented:
                return .send(.gallery(.onPresented))

            case let .gallery(.delegate(delegate)):
                if case .openLogin = delegate {
                    return .send(.delegate(.openLogin))
                }
                guard let next = GalleryNavigation.nextScreen(for: .gallery(.delegate(delegate)))
                else { return .none }
                return GalleryNavigation.presentationEffect(
                    id: state.path.appendGuardingDuplicate(next),
                    screen: next,
                    embed: { .path(.element(id: $0, action: $1)) }
                )

            // A vote's answer goes to the detail's own copy of the comment, with no fetch of the whole detail.
            case let .path(.element(id: _, action: .comments(.delegate(.commentVoted(gid, commentID, score, vote))))):
                let action = GalleryReducer.Action.applyCommentVote(commentID: commentID, score: score, vote: vote)
                if state.gallery.gid == gid {
                    return .send(.gallery(action))
                }
                guard let id = state.path.galleryID(forGID: gid) else { return .none }
                return .send(.path(.element(id: id, action: .gallery(action))))

            case let .path(.element(id: _, action: .comments(.delegate(.performedCommentAction(gid))))):
                if state.gallery.gid == gid {
                    return .send(.gallery(.fetchGalleryDetail))
                }
                guard let id = state.path.galleryID(forGID: gid) else { return .none }
                return .send(.path(.element(id: id, action: .gallery(.fetchGalleryDetail))))

            case let .path(.element(id: _, action: elementAction)):
                if GalleryNavigation.requestsLogin(for: elementAction) {
                    return .send(.delegate(.openLogin))
                }
                guard let next = GalleryNavigation.nextScreen(for: elementAction) else { return .none }
                return GalleryNavigation.presentationEffect(
                    id: state.path.appendGuardingDuplicate(next),
                    screen: next,
                    embed: { .path(.element(id: $0, action: $1)) }
                )

            case .binding, .delegate, .gallery, .path:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
    }
}
