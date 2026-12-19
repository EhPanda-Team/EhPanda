import AnalyticsClient
public import AppComponents
public import AppModels
import AppTools
public import ComposableArchitecture
import CookieClient
import GalleryClient
public import GalleryFeature
import HapticsClient
import Resources

@Reducer
public struct ToplistsReducer: Sendable {
    public enum Delegate: Equatable, Sendable {
        case pushGallery(Gallery)
    }

    public enum Alert: Equatable, Sendable {
        case performJumpPage
    }

    private enum CancelID {
        case fetchGalleries, fetchMoreGalleries
    }

    @ObservableState
    public struct State: Equatable {
        @SharedReader(.tagTranslator) public var tagTranslator: TagTranslator
        @SharedReader(.setting) public var setting: Setting
        public var reading = GalleryReadingReducer.State()
        public var favorites = GalleryFavoritesReducer.State()
        public var keyword = ""
        public var jumpPageIndex = ""
        @Presents public var alert: AppAlertState<Alert>?

        public var type: ToplistsType = .yesterday

        var filteredGalleries: [Gallery]? {
            guard !keyword.isEmpty else { return galleries }
            return galleries?.filter({ $0.titleMatches(keyword) })
        }

        public var rawGalleries = [ToplistsType: [Gallery]]()
        public var rawPageNumber = [ToplistsType: PageNumber]()
        public var rawLoadingState = [ToplistsType: LoadingState]()
        public var rawFooterLoadingState = [ToplistsType: LoadingState]()

        var galleries: [Gallery]? {
            rawGalleries[type]
        }
        var pageNumber: PageNumber? {
            rawPageNumber[type]
        }
        var loadingState: LoadingState? {
            rawLoadingState[type]
        }
        var footerLoadingState: LoadingState? {
            rawFooterLoadingState[type]
        }

        public init() {}
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case onPresented
        case delegate(Delegate)
        case reading(GalleryReadingReducer.Action)
        case favorites(GalleryFavoritesReducer.Action)
        case setToplistsType(ToplistsType)

        case alert(PresentationAction<Alert>)
        case presentJumpPageAlert

        case fetchGalleries(pageNum: Int? = nil)
        case fetchGalleriesDone(
            type: ToplistsType, result: Result<(pageNumber: PageNumber, galleries: [Gallery]), AppError>
        )
        case fetchMoreGalleries
        case fetchMoreGalleriesDone(
            type: ToplistsType, result: Result<(pageNumber: PageNumber, galleries: [Gallery]), AppError>
        )
    }

    @Dependency(\.cookieClient) private var cookieClient
    @Dependency(\.galleryClient) private var galleryClient
    @Dependency(\.hapticsClient) private var hapticsClient

    public init() {}

    public var body: some Reducer<State, Action> {
        BindingReducer()
        Scope(\.reading, action: \.reading, GalleryReadingReducer.init)
        Scope(\.favorites, action: \.favorites, GalleryFavoritesReducer.init)

        Reduce { state, action in
            switch action {
            case .binding:
                return .none

            // Presentation-driven lifecycle: the presenting reducer sends this as part of the
            // state transition that pushes this screen, replacing the former view `onAppear`.
            // The empty guard keeps it idempotent — re-presenting a populated list refetches nothing.
            case .onPresented:
                guard state.galleries?.isEmpty != false else { return .none }
                return .send(.fetchGalleries())

            case .delegate(.pushGallery):
                state.reading.cancelOpening()
                return .none

            case .reading, .favorites:
                return .none

            case .setToplistsType(let type):
                guard type != state.type else { return .none }
                state.type = type
                state.reading.cancelOpening()
                guard state.galleries?.isEmpty != false else { return .none }
                return .send(.fetchGalleries())

            case .alert(.presented(.performJumpPage)):
                guard let index = Int(state.jumpPageIndex),
                      let pageNumber = state.pageNumber,
                      index > 0, index <= pageNumber.maximum + 1 else {
                    return .run(operation: { _ in await hapticsClient.generateNotificationFeedback(.error) })
                }
                return .send(.fetchGalleries(pageNum: index - 1))

            case .alert:
                return .none

            case .presentJumpPageAlert:
                let maximumPage = (state.pageNumber?.maximum ?? 0) + 1
                state.alert = AppAlertState(
                    title: {
                        TextState(localized: .RLocalizable.jumpPage)
                    },
                    textField: .init(
                        placeholder: TextState(localized: .pageNumber),
                        keyboard: .numberPad
                    ),
                    actions: {
                        ButtonState(action: .performJumpPage) {
                            TextState(localized: .go)
                        }
                        ButtonState(role: .cancel) {
                            TextState(localized: .RLocalizable.cancel)
                        }
                    },
                    message: {
                        TextState(localized: .jumpPageDescription(max: maximumPage))
                    }
                )
                return .run(operation: { _ in await hapticsClient.generateFeedback(.light) })

            case .fetchGalleries(let pageNum):
                guard state.loadingState != .loading else { return .none }
                state.rawLoadingState[state.type] = .loading
                if state.pageNumber == nil {
                    state.rawPageNumber[state.type] = PageNumber()
                } else {
                    state.rawPageNumber[state.type]?.resetPages()
                }
                let host = state.setting.galleryHost
                return .run { [type = state.type] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await galleryClient.fetchToplistsGalleries(host, type.categoryIndex, pageNum)
                    }
                    await send(.fetchGalleriesDone(type: type, result: result))
                }
                .cancellable(id: CancelID.fetchGalleries)

            case .fetchGalleriesDone(let type, let result):
                state.rawLoadingState[type] = .idle
                switch result {
                case .success(let (pageNumber, galleries)):
                    GalleryFavoritesReducer.State.reconcileFetchedGalleries(
                        galleries,
                        didLogin: cookieClient.didLogin,
                        into: state.favorites.$favoriteMarks
                    )
                    // The page's index is kept even when the page is empty, since the next page is fetched from it.
                    state.rawPageNumber[type] = pageNumber
                    state.rawGalleries[type] = galleries
                    guard galleries.isEmpty else { return .none }
                    state.rawLoadingState[type] = .failed(.notFound)
                    return pageNumber.hasNextPage() ? .send(.fetchMoreGalleries) : .none
                case .failure(let error):
                    state.rawLoadingState[type] = .failed(error)
                }
                return .none

            case .fetchMoreGalleries:
                let pageNumber = state.pageNumber ?? .init()
                guard pageNumber.hasNextPage(),
                      state.footerLoadingState != .loading
                else { return .none }
                state.rawFooterLoadingState[state.type] = .loading
                let pageNum = pageNumber.current + 1
                let host = state.setting.galleryHost
                return .run { [type = state.type] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await galleryClient.fetchMoreToplistsGalleries(host, type.categoryIndex, pageNum)
                    }
                    await send(.fetchMoreGalleriesDone(type: type, result: result))
                }
                .cancellable(id: CancelID.fetchMoreGalleries)

            case .fetchMoreGalleriesDone(let type, let result):
                state.rawFooterLoadingState[type] = .idle
                switch result {
                case .success(let (pageNumber, galleries)):
                    GalleryFavoritesReducer.State.reconcileFetchedGalleries(
                        galleries,
                        didLogin: cookieClient.didLogin,
                        into: state.favorites.$favoriteMarks
                    )
                    let previous = state.rawPageNumber[type] ?? .init()
                    state.rawPageNumber[type] = pageNumber
                    if state.rawGalleries[type, default: []].appendNew(galleries) > 0 {
                        state.rawLoadingState[type] = .idle
                        return .none
                    }
                    // A ranking shifts while it is read, so a page can hold only galleries already listed. Nothing new
                    // leaves the last gallery where it was, so no scroll will ask again: go on from here.
                    return pageNumber.advances(from: previous) ? .send(.fetchMoreGalleries) : .none

                case .failure(let error):
                    state.rawFooterLoadingState[type] = .failed(error)
                }
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
        .signalsErrors(of: \.rawLoadingState, on: .toplists)
        .signalsErrors(of: \.rawFooterLoadingState, on: .toplists)
    }
}
