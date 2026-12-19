import AnalyticsClient
public import AppModels
import AppTools
public import ComposableArchitecture
import CookieClient
public import FiltersFeature
import GalleryClient
import HapticsClient
import NetworkingFeature
public import QuickSearchFeature
public import Sharing

@Reducer
public struct GallerySearchReducer: Sendable {
    @Reducer
    public enum Destination {
        case filters(FiltersReducer)
        case quickSearch(QuickSearchReducer)
        case newSavedSearch(NewSavedSearchReducer)
    }

    public enum Delegate: Equatable, Sendable {
        case pushGallery(Gallery)
    }

    private enum CancelID {
        case fetchGalleries, fetchMoreGalleries
    }

    @ObservableState
    public struct State: Equatable {
        @SharedReader(.searchFilter) public var searchFilter: Filter
        @SharedReader(.tagTranslator) public var tagTranslator: TagTranslator
        @SharedReader(.setting) public var setting: Setting
        @SharedReader(.savedSearches) public var savedSearches: [SavedSearch]
        public var reading = GalleryReadingReducer.State()
        public var favorites = GalleryFavoritesReducer.State()
        @Presents public var destination: Destination.State?
        public var keyword = ""
        public var lastKeyword = ""

        public var galleries = [Gallery]()
        public var pageNumber = PageNumber()
        public var loadingState: LoadingState = .idle
        public var footerLoadingState: LoadingState = .idle

        public init(keyword: String = "") {
            self.keyword = keyword
            self.lastKeyword = keyword
        }

        /// Whether Save Search is enabled for the keyword this page shows.
        public var canSaveSearch: Bool {
            NewSavedSearchReducer.canSave(keyword: lastKeyword, into: savedSearches)
        }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case delegate(Delegate)
        case reading(GalleryReadingReducer.Action)
        case favorites(GalleryFavoritesReducer.Action)
        case filtersButtonTapped
        case quickSearchButtonTapped
        case saveSearchButtonTapped
        case destination(PresentationAction<Destination.Action>)

        case onPresented
        case fetchGalleries(String? = nil)
        case fetchGalleriesDone(Result<(pageNumber: PageNumber, galleries: [Gallery]), AppError>)
        case fetchMoreGalleries
        case fetchMoreGalleriesDone(Result<(pageNumber: PageNumber, galleries: [Gallery]), AppError>)
    }

    @Dependency(\.analyticsClient) private var analyticsClient
    @Dependency(\.cookieClient) private var cookieClient
    @Dependency(\.galleryClient) private var galleryClient
    @Dependency(\.hapticsClient) private var hapticsClient
    @Dependency(\.uuid) private var uuid

    public init() {}

    public var body: some Reducer<State, Action> {
        BindingReducer()
        Scope(\.reading, action: \.reading, GalleryReadingReducer.init)
            .onChange(of: \.keyword) { _, state in
                if !state.keyword.isEmpty {
                    state.lastKeyword = state.keyword
                }
                return .none
            }
        Scope(\.favorites, action: \.favorites, GalleryFavoritesReducer.init)

        Reduce { state, action in
            switch action {
            case .binding:
                return .none

            case .delegate(.pushGallery):
                state.reading.cancelOpening()
                return .none

            case .reading, .favorites:
                return .none

            case .filtersButtonTapped:
                state.destination = .filters(FiltersReducer.State())
                // Presenting the sheet loads the persisted filters into it, replacing the form's
                // former `onAppear`. Every screen that presents Filters must send this.
                return .merge(
                    .run(operation: { _ in analyticsClient.send(.filterPanelOpened(.detailSearch)) }),
                    .send(.destination(.presented(.filters(.fetchFilters))))
                )

            case .quickSearchButtonTapped:
                state.destination = .quickSearch(QuickSearchReducer.State())
                return .run(operation: { _ in analyticsClient.send(.quickSearchPanelOpened(.detailSearch)) })

            case .saveSearchButtonTapped:
                guard state.canSaveSearch else { return .none }
                state.destination = .newSavedSearch(NewSavedSearchReducer.State(id: uuid(), keyword: state.lastKeyword))
                return .none

            case .destination:
                return .none

            // Presentation-driven lifecycle: the host sends this in the state transition that pushes
            // this screen, replacing the former view `onAppear`. The empty guard keeps it idempotent.
            case .onPresented:
                guard state.galleries.isEmpty else { return .none }
                return .send(.fetchGalleries(state.keyword))

            case .fetchGalleries(let keyword):
                guard state.loadingState != .loading else { return .none }
                if let keyword = keyword {
                    state.keyword = keyword
                    state.lastKeyword = keyword
                }
                state.loadingState = .loading
                state.pageNumber.resetPages()
                let filter = state.searchFilter
                let host = state.setting.galleryHost
                return .run { [lastKeyword = state.lastKeyword] send in
                    do throws(AppError) {
                        let response = try await galleryClient.fetchSearchGalleries(host, lastKeyword, filter)
                        await send(
                            .fetchGalleriesDone(.success((response.pageNumber, response.galleries)))
                        )
                    } catch {
                        await send(.fetchGalleriesDone(.failure(error)))
                    }
                }
                .cancellable(id: CancelID.fetchGalleries)

            case .fetchGalleriesDone(let result):
                state.loadingState = .idle
                switch result {
                case .success(let (pageNumber, galleries)):
                    GalleryFavoritesReducer.State.reconcileFetchedGalleries(
                        galleries,
                        didLogin: cookieClient.didLogin,
                        into: state.favorites.$favoriteMarks
                    )
                    // The page's cursor is kept even when the page is empty, since the next page is fetched from it.
                    state.pageNumber = pageNumber
                    state.galleries = galleries
                    guard galleries.isEmpty else { return .none }
                    state.loadingState = .failed(.notFound)
                    return pageNumber.hasNextPage() ? .send(.fetchMoreGalleries) : .none
                case .failure(let error):
                    state.loadingState = .failed(error)
                }
                return .none

            case .fetchMoreGalleries:
                guard state.footerLoadingState != .loading,
                      let cursor = state.pageNumber.nextCursor
                else { return .none }
                state.footerLoadingState = .loading
                let filter = state.searchFilter
                let host = state.setting.galleryHost
                return .run { [lastKeyword = state.lastKeyword] send in
                    do throws(AppError) {
                        let response = try await galleryClient.fetchMoreSearchGalleries(
                            host, lastKeyword, filter, cursor
                        )
                        await send(
                            .fetchMoreGalleriesDone(
                                .success((response.pageNumber, response.galleries))
                            )
                        )
                    } catch {
                        await send(.fetchMoreGalleriesDone(.failure(error)))
                    }
                }
                .cancellable(id: CancelID.fetchMoreGalleries)

            case .fetchMoreGalleriesDone(let result):
                state.footerLoadingState = .idle
                switch result {
                case .success(let (pageNumber, galleries)):
                    GalleryFavoritesReducer.State.reconcileFetchedGalleries(
                        galleries,
                        didLogin: cookieClient.didLogin,
                        into: state.favorites.$favoriteMarks
                    )
                    let previous = state.pageNumber
                    state.pageNumber = pageNumber
                    if state.galleries.appendNew(galleries) > 0 {
                        state.loadingState = .idle
                        return .none
                    }
                    // Nothing new leaves the last gallery where it was, so no scroll will ask again: go on from here.
                    return pageNumber.advances(from: previous) ? .send(.fetchMoreGalleries) : .none

                case .failure(let error):
                    state.footerLoadingState = .failed(error)
                }
                return .none
            }
        }
        .haptics(
            unwrapping: \.destination,
            case: \.quickSearch,
            hapticsClient: hapticsClient
        )
        .haptics(
            unwrapping: \.destination,
            case: \.newSavedSearch,
            hapticsClient: hapticsClient
        )
        .haptics(
            unwrapping: \.destination,
            case: \.filters,
            hapticsClient: hapticsClient
        )
        .ifLet(\.$destination, action: \.destination)
        .signalsErrors(of: \.loadingState.failed, on: .detailSearch)
        .signalsErrors(of: \.footerLoadingState.failed, on: .detailSearch)
    }
}

extension GallerySearchReducer.Destination.State: Equatable, Sendable {}
