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
public import ReadingFeature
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
        case openMacReader(ReadingReducer.State)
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
        @SharedReader(.siteFilterRules) public var siteFilterRules: SiteFilterRules
        @SharedReader(.user) public var user: User
        public var reading = GalleryReadingReducer.State()
        public var favorites = GalleryFavoritesReducer.State()
        @Presents public var destination: Destination.State?
        public var keyword = ""
        public var lastKeyword = ""

        public var galleries = [Gallery]()
        public var pageNumber = PageNumber()
        public var loadingState: LoadingState = .idle
        public var footerLoadingState: LoadingState = .idle
        public var isSignedIn = false
        public var skip = SiteListSkip()

        public init(keyword: String = "") {
            #if os(macOS)
            self.keyword = ""
            #else
            self.keyword = keyword
            #endif
            self.lastKeyword = keyword
        }

        public var siteListFilter: SiteListFilter {
            SiteListFilter(rules: siteFilterRules, myTags: isSignedIn ? user.myTags : nil)
        }

        public var visibleGalleries: [Gallery] {
            siteListFilter.visible(galleries)
        }

        public var filteredEmptyState: FilteredEmptyKind? {
            SiteListSkip.filteredEmptyKind(
                hasRawGalleries: !galleries.isEmpty,
                hasVisibleGalleries: !visibleGalleries.isEmpty,
                isIdle: loadingState == .idle,
                hasNextPage: pageNumber.hasNextPage()
            )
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
        case loadMoreTapped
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

            case .delegate(.openMacReader):
                return .none

            case .reading(.delegate(.openMacReader(let readingState))):
                return .send(.delegate(.openMacReader(readingState)))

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
                return .send(.fetchGalleries(state.lastKeyword))

            case .fetchGalleries(let keyword):
                guard state.loadingState != .loading else { return .none }
                if let keyword = keyword {
                    #if os(macOS)
                    state.keyword = ""
                    #else
                    state.keyword = keyword
                    #endif
                    state.lastKeyword = keyword
                } else {
                    #if os(macOS)
                    state.keyword = ""
                    #endif
                }
                state.loadingState = .loading
                state.pageNumber.resetPages()
                state.skip.reset()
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
                    state.isSignedIn = cookieClient.didLogin
                    // The page's cursor is kept even when the page is empty, since the next page is fetched from it.
                    state.pageNumber = pageNumber
                    state.galleries = galleries
                    return Self.settleFirstPage(&state)
                case .failure(let error):
                    state.loadingState = .failed(error)
                }
                return .none

            case .fetchMoreGalleries:
                guard state.footerLoadingState != .loading, !state.skip.isCapped,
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
                    state.isSignedIn = cookieClient.didLogin
                    let previous = state.pageNumber
                    state.pageNumber = pageNumber
                    let addedCount = state.galleries.appendNew(galleries)
                    let addedGalleries = Array(state.galleries.suffix(addedCount))
                    let step = state.skip.nextPage(
                        addedRawCount: addedCount,
                        addedVisibleCount: state.siteListFilter.visible(addedGalleries).count,
                        pageNumber: pageNumber,
                        previous: previous
                    )
                    switch step {
                    case .fetchNext:
                        if addedCount > 0, state.visibleGalleries.isEmpty {
                            state.loadingState = .loading
                        }
                        return .send(.fetchMoreGalleries)
                    case .siteEmpty, .settled, .capped, .ended:
                        if addedCount > 0 || state.loadingState == .loading {
                            state.loadingState = .idle
                        }
                        return .none
                    }

                case .failure(let error):
                    if state.loadingState == .loading {
                        state.loadingState = .failed(error)
                    } else {
                        state.footerLoadingState = .failed(error)
                    }
                }
                return .none

            case .loadMoreTapped:
                guard state.footerLoadingState != .loading, state.pageNumber.nextCursor != nil else { return .none }
                state.skip.reset()
                if state.visibleGalleries.isEmpty {
                    state.loadingState = .loading
                }
                return .send(.fetchMoreGalleries)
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

    private static func settleFirstPage(_ state: inout State) -> Effect<Action> {
        let step = state.skip.firstPage(
            rawCount: state.galleries.count,
            visibleCount: state.visibleGalleries.count,
            pageNumber: state.pageNumber
        )
        switch step {
        case .siteEmpty:
            state.loadingState = .failed(.notFound)
            return state.pageNumber.hasNextPage() ? .send(.fetchMoreGalleries) : .none
        case .fetchNext:
            state.loadingState = .loading
            return .send(.fetchMoreGalleries)
        case .settled, .capped, .ended:
            return .none
        }
    }
}

extension GallerySearchReducer.Destination.State: Equatable, Sendable {}
