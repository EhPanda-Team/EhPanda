import AnalyticsClient
import AppModels
public import ComposableArchitecture
public import GalleryFeature

@Reducer
public struct HomeSheetReducer {
    @Reducer
    public enum RootFeature {
        case frontPage(FrontPageReducer)
        case popular(PopularReducer)
        case toplists(ToplistsReducer)
        case watched(WatchedReducer)
        case history(HistoryReducer)
        case gallery(GallerySheetReducer)
    }

    @ObservableState
    public struct State: Equatable {
        public var root: RootFeature.State
        public let side: HomePane
        @Presents public var gallery: GallerySheetReducer.State?

        public init(root: RootFeature.State, side: HomePane) {
            self.root = root
            self.side = side
        }

        public var readingFlushAction: Action? {
            if let action = gallery?.readingFlushAction {
                return .gallery(.presented(action))
            }
            switch root {
            case .frontPage(let state):
                return state.reading.flushAction.map({ .root(.frontPage(.reading($0))) })
            case .popular(let state):
                return state.reading.flushAction.map({ .root(.popular(.reading($0))) })
            case .toplists(let state):
                return state.reading.flushAction.map({ .root(.toplists(.reading($0))) })
            case .watched(let state):
                return state.reading.flushAction.map({ .root(.watched(.reading($0))) })
            case .history(let state):
                return state.reading.flushAction.map({ .root(.history(.reading($0))) })
            case .gallery(let root):
                return root.readingFlushAction.map({ .root(.gallery($0)) })
            }
        }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case onPresented
        case root(RootFeature.Action)
        case gallery(PresentationAction<GallerySheetReducer.Action>)
    }

    @Dependency(\.analyticsClient) private var analyticsClient

    public init() {}

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Scope(\.root, action: \.root) { RootFeature.body }
        Reduce { state, action in
            switch action {
            case .onPresented:
                switch state.root {
                case .frontPage:
                    return .send(.root(.frontPage(.onPresented)))
                case .popular:
                    return .send(.root(.popular(.onPresented)))
                case .toplists:
                    return .send(.root(.toplists(.onPresented)))
                case .watched:
                    return .send(.root(.watched(.onPresented)))
                case .history:
                    return .send(.root(.history(.onPresented)))
                case .gallery(let gallery):
                    return .merge(.send(.root(.gallery(.onPresented))), galleryOpened(gallery.gallery.gallery))
                }

            case .root(.frontPage(.delegate(.pushGallery(let gallery)))),
                 .root(.popular(.delegate(.pushGallery(let gallery)))),
                 .root(.toplists(.delegate(.pushGallery(let gallery)))),
                 .root(.watched(.delegate(.pushGallery(let gallery)))),
                 .root(.history(.delegate(.pushGallery(let gallery)))):
                guard state.gallery == nil else { return .none }
                state.gallery = .init(gallery: .init(gallery: gallery))
                return .merge(.send(.gallery(.presented(.onPresented))), galleryOpened(gallery))

            case .root(.frontPage(.delegate(.pushHeroGallery(let gallery, let origin)))),
                 .root(.popular(.delegate(.pushHeroGallery(let gallery, let origin)))),
                 .root(.toplists(.delegate(.pushHeroGallery(let gallery, let origin)))),
                 .root(.watched(.delegate(.pushHeroGallery(let gallery, let origin)))),
                 .root(.history(.delegate(.pushHeroGallery(let gallery, let origin)))):
                guard state.gallery == nil else { return .none }
                state.gallery = .init(gallery: .init(gallery: gallery, heroOrigin: origin))
                return .merge(.send(.gallery(.presented(.onPresented))), galleryOpened(gallery))

            case .binding, .root, .gallery:
                return .none
            }
        }
        .ifLet(\.$gallery, action: \.gallery, destination: GallerySheetReducer.init)
    }

    private func galleryOpened(_ gallery: Gallery) -> Effect<Action> {
        .run { [analyticsClient] _ in
            analyticsClient.send(.galleryDetailOpened(
                category: gallery.category,
                tagNamespaces: TagNamespaceCounts(tags: gallery.tags)
            ))
        }
    }
}

extension HomeSheetReducer.RootFeature.State: Equatable {}
