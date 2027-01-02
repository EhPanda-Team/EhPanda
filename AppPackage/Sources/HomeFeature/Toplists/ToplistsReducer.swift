import AnalyticsClient
public import AppComponents
public import AppModels
public import AppTools
public import ComposableArchitecture
import CookieClient
import GalleryClient
public import GalleryFeature
import HapticsClient
public import ReadingFeature
import Resources

@Reducer
public struct ToplistsReducer: Sendable {
    public enum Delegate: Equatable, Sendable {
        case pushGallery(Gallery)
        case pushHeroGallery(Gallery, heroOrigin: GalleryHeroID)
        case openMacReader(ReadingReducer.State)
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
        @SharedReader(.siteFilterRules) public var siteFilterRules: SiteFilterRules
        @SharedReader(.user) public var user: User
        public var reading = GalleryReadingReducer.State()
        public var favorites = GalleryFavoritesReducer.State()
        public var keyword = ""
        public var jumpPageIndex = ""
        @Presents public var alert: AppAlertState<Alert>?

        public var type: ToplistsType = .yesterday

        var displayedGalleries: [Gallery] {
            let visibleGalleries = visibleGalleries
            guard !keyword.isEmpty else { return visibleGalleries }
            return visibleGalleries.filter({ $0.titleMatches(keyword) })
        }

        public var rawGalleries = [ToplistsType: [Gallery]]()
        public var rawPageNumber = [ToplistsType: PageNumber]()
        public var rawLoadingState = [ToplistsType: LoadingState]()
        public var rawFooterLoadingState = [ToplistsType: LoadingState]()
        public var rawSkip = Dictionary(uniqueKeysWithValues: ToplistsType.allCases.map({ ($0, SiteListSkip()) }))
        public var isSignedIn = false

        var galleries: [Gallery]? {
            rawGalleries[type]
        }
        var pageNumber: PageNumber? {
            rawPageNumber[type]
        }
        public var loadingState: LoadingState? {
            rawLoadingState[type]
        }
        var footerLoadingState: LoadingState? {
            rawFooterLoadingState[type]
        }
        var skip: SiteListSkip {
            rawSkip[type] ?? SiteListSkip()
        }
        var visibleGalleries: [Gallery] {
            visibleGalleries(for: type)
        }
        var filteredEmptyState: FilteredEmptyKind? {
            filteredEmptyState(for: type)
        }

        public init() {}

        public var siteListFilter: SiteListFilter {
            SiteListFilter(rules: siteFilterRules, myTags: isSignedIn ? user.myTags : nil)
        }

        func visibleGalleries(for type: ToplistsType) -> [Gallery] {
            siteListFilter.visible(rawGalleries[type] ?? [])
        }

        func filteredEmptyState(for type: ToplistsType) -> FilteredEmptyKind? {
            SiteListSkip.filteredEmptyKind(
                hasRawGalleries: rawGalleries[type]?.isEmpty == false,
                hasVisibleGalleries: !visibleGalleries(for: type).isEmpty,
                isIdle: (rawLoadingState[type] ?? .idle) == .idle,
                hasNextPage: rawPageNumber[type]?.hasNextPage() == true
            )
        }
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
        case loadMoreTapped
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

            case .delegate(.pushGallery), .delegate(.pushHeroGallery):
                state.reading.cancelOpening()
                return .none

            case .delegate(.openMacReader):
                return .none

            case .reading(.delegate(.openMacReader(let readingState))):
                return .send(.delegate(.openMacReader(readingState)))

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
                state.rawSkip[state.type] = SiteListSkip()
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
                    state.isSignedIn = cookieClient.didLogin
                    // The page's index is kept even when the page is empty, since the next page is fetched from it.
                    state.rawPageNumber[type] = pageNumber
                    state.rawGalleries[type] = galleries
                    return Self.settleFirstPage(&state, type: type)
                case .failure(let error):
                    state.rawLoadingState[type] = .failed(error)
                }
                return .none

            case .fetchMoreGalleries:
                let pageNumber = state.pageNumber ?? .init()
                guard pageNumber.hasNextPage(),
                      state.footerLoadingState != .loading,
                      !state.skip.isCapped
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
                    state.isSignedIn = cookieClient.didLogin
                    let previous = state.rawPageNumber[type] ?? .init()
                    state.rawPageNumber[type] = pageNumber
                    // A ranking shifts while it is read, so a page can hold only galleries already listed. Nothing new
                    // leaves the last gallery where it was, so no scroll will ask again: go on from here.
                    let addedCount = state.rawGalleries[type, default: []].appendNew(galleries)
                    let addedGalleries = Array((state.rawGalleries[type] ?? []).suffix(addedCount))
                    let step = state.rawSkip[type, default: SiteListSkip()].nextPage(
                        addedRawCount: addedCount,
                        addedVisibleCount: state.siteListFilter.visible(addedGalleries).count,
                        pageNumber: pageNumber,
                        previous: previous
                    )
                    switch step {
                    case .fetchNext where type == state.type:
                        if addedCount > 0, state.visibleGalleries(for: type).isEmpty {
                            state.rawLoadingState[type] = .loading
                        }
                        return .send(.fetchMoreGalleries)
                    case .fetchNext, .siteEmpty, .settled, .capped, .ended:
                        if addedCount > 0 || state.rawLoadingState[type] == .loading {
                            state.rawLoadingState[type] = .idle
                        }
                        return .none
                    }

                case .failure(let error):
                    if state.rawLoadingState[type] == .loading {
                        state.rawLoadingState[type] = .failed(error)
                    } else {
                        state.rawFooterLoadingState[type] = .failed(error)
                    }
                }
                return .none

            case .loadMoreTapped:
                guard state.footerLoadingState != .loading, state.pageNumber?.hasNextPage() == true else {
                    return .none
                }
                state.rawSkip[state.type] = SiteListSkip()
                if state.visibleGalleries.isEmpty {
                    state.rawLoadingState[state.type] = .loading
                }
                return .send(.fetchMoreGalleries)
            }
        }
        .ifLet(\.$alert, action: \.alert)
        .signalsErrors(of: \.rawLoadingState, on: .toplists)
        .signalsErrors(of: \.rawFooterLoadingState, on: .toplists)
    }

    private static func settleFirstPage(_ state: inout State, type: ToplistsType) -> Effect<Action> {
        let pageNumber = state.rawPageNumber[type] ?? .init()
        let step = state.rawSkip[type, default: SiteListSkip()].firstPage(
            rawCount: state.rawGalleries[type]?.count ?? 0,
            visibleCount: state.visibleGalleries(for: type).count,
            pageNumber: pageNumber
        )
        switch step {
        case .siteEmpty:
            state.rawLoadingState[type] = .failed(.notFound)
            return pageNumber.hasNextPage() ? .send(.fetchMoreGalleries) : .none
        case .fetchNext where type == state.type:
            state.rawLoadingState[type] = .loading
            return .send(.fetchMoreGalleries)
        case .fetchNext, .settled, .capped, .ended:
            return .none
        }
    }
}
