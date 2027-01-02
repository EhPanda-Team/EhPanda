import AnalyticsClient
public import AppModels
public import AppTools
public import ComposableArchitecture
import CookieClient
public import DateSeekFeature
import DownloadClient
public import FiltersFeature
public import Foundation
import GalleryClient
public import GalleryFeature
import HapticsClient
public import NetworkingFeature
public import QuickSearchFeature
public import ReadingFeature
public import Sharing

@Reducer
public struct SearchReducer: Sendable {
    public enum Delegate: Equatable, Sendable {
        case pushGallery(Gallery)
        case pushHeroGallery(Gallery, heroOrigin: GalleryHeroID)
        case searchPerformed(String)
        case openMacReader(ReadingReducer.State)
        case openLogin
    }

    @Reducer
    public enum Destination {
        case filters(FiltersReducer)
        case quickSearch(QuickSearchReducer)
        case newSavedSearch(NewSavedSearchReducer)
        case dateSeek(DateSeekReducer)
        case imageSearch(ImageSearchReducer)
    }

    private enum CancelID {
        case fetchGalleries, fetchMoreGalleries, observeDownloads, fetchDateSeekGalleries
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
        public var source: SearchSource = .keyword("")
        public var imagePreviewData: Data?
        public var isImageSearchNoHits = false

        public var galleries = [Gallery]()
        public var pageNumber = PageNumber()
        public var dateSeekNavigation: DateSeekNavigation?
        public var loadingState: LoadingState = .idle
        public var footerLoadingState: LoadingState = .idle
        public var downloadBadges = [String: DownloadBadge]()
        public var isSignedIn = false
        public var skip = SiteListSkip()

        public init(keyword: String = "") {
            self.keyword = keyword
            lastKeyword = keyword
            source = .keyword(keyword)
        }

        public init(imageSession: ImageSearchSession) {
            keyword = ""
            lastKeyword = ""
            source = .image(imageSession.source)
            imagePreviewData = imageSession.previewData
        }

        public var imageSearchSource: ImageSearchSource? {
            switch source {
            case .image(let imageSource):
                imageSource
            case .keyword:
                nil
            }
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
            !source.is(\.image)
                && NewSavedSearchReducer.canSave(keyword: lastKeyword, into: savedSearches)
        }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case onPresented
        case delegate(Delegate)
        case reading(GalleryReadingReducer.Action)
        case favorites(GalleryFavoritesReducer.Action)
        case filtersButtonTapped
        case quickSearchButtonTapped
        case saveSearchButtonTapped
        case dateSeekButtonTapped(DateSeekNavigation)
        case imageSearchButtonTapped
        case openLoginTapped
        case destination(PresentationAction<Destination.Action>)

        case fetchGalleries(String? = nil)
        case fetchGalleriesDone(Result<GalleriesResult, AppError>)
        case fetchMoreGalleries
        case fetchMoreGalleriesDone(Result<GalleriesResult, AppError>)
        case loadMoreTapped
        case observeDownloads
        case observeDownloadsDone([DownloadedGallery])
        case performDateSeekDone(Result<GalleriesResult, AppError>)
    }

    @Dependency(\.analyticsClient) private var analyticsClient
    @Dependency(\.cookieClient) private var cookieClient
    @Dependency(\.downloadClient) private var downloadClient
    @Dependency(\.galleryClient) private var galleryClient
    @Dependency(\.hapticsClient) private var hapticsClient
    @Dependency(\.uuid) private var uuid

    public init() {}

    public var body: some Reducer<State, Action> {
        BindingReducer()
        Scope(\.reading, action: \.reading, GalleryReadingReducer.init)
            .onChange(of: \.keyword) { _, state in
                if !state.source.is(\.image), !state.keyword.isEmpty {
                    state.lastKeyword = state.keyword
                    state.source = .keyword(state.keyword)
                }
                return .none
            }
        Scope(\.favorites, action: \.favorites, GalleryFavoritesReducer.init)

        Reduce { state, action in
            switch action {
            case .binding:
                return .none

            // Presentation-driven lifecycle: the presenting reducer sends this as part of the
            // state transition that pushes this screen, replacing the former view `onAppear`.
            // The empty guard keeps it idempotent — re-presenting a populated list refetches nothing.
            case .onPresented:
                guard state.galleries.isEmpty else { return .send(.observeDownloads) }
                return .merge(
                    .send(.observeDownloads),
                    .send(.fetchGalleries())
                )

            case .delegate(.pushGallery), .delegate(.pushHeroGallery):
                state.reading.cancelOpening()
                return .none

            case .delegate:
                return .none

            case .reading(.delegate(.openMacReader(let readingState))):
                return .send(.delegate(.openMacReader(readingState)))

            case .reading, .favorites:
                return .none

            case .filtersButtonTapped:
                state.destination = .filters(FiltersReducer.State())
                // Presenting the sheet loads the persisted filters into it, replacing the form's
                // former `onAppear`. Every screen that presents Filters must send this.
                // Records that the filter panel was opened from the Search surface (D-14).
                return .merge(
                    .send(.destination(.presented(.filters(.fetchFilters)))),
                    .run(operation: { _ in analyticsClient.send(.filterPanelOpened(.search)) })
                )

            case .quickSearchButtonTapped:
                state.destination = .quickSearch(QuickSearchReducer.State())
                // Records that the quick-search panel was opened from the Search surface (D-14).
                return .run(operation: { _ in analyticsClient.send(.quickSearchPanelOpened(.search)) })

            case .saveSearchButtonTapped:
                guard state.canSaveSearch else { return .none }
                state.destination = .newSavedSearch(NewSavedSearchReducer.State(id: uuid(), keyword: state.lastKeyword))
                return .none

            case .dateSeekButtonTapped(let navigation):
                state.destination = .dateSeek(.init(navigation: navigation))
                return .none

            case .imageSearchButtonTapped:
                let options = state.imageSearchSource?.options ?? ImageSearchOptions()
                state.destination = .imageSearch(
                    ImageSearchReducer.State(options: options, previewData: state.imagePreviewData)
                )
                return .send(.destination(.presented(.imageSearch(.onPresented))))

            case .openLoginTapped:
                return .send(.delegate(.openLogin))

            case .destination(.presented(.imageSearch(.delegate(.completed(let session))))):
                state.destination = nil
                state.source = .image(session.source)
                state.imagePreviewData = session.previewData
                state.keyword = ""
                state.lastKeyword = ""
                state.galleries = []
                state.isImageSearchNoHits = false
                state.loadingState = .idle
                state.footerLoadingState = .idle
                return .send(.fetchGalleries())

            case .destination(.presented(.imageSearch(.delegate(.openLogin)))):
                state.destination = nil
                return .send(.delegate(.openLogin))

            case .fetchGalleries(let keyword):
                if let keyword = keyword {
                    state.keyword = keyword
                    state.lastKeyword = keyword
                    state.source = .keyword(keyword)
                    state.imagePreviewData = nil
                    state.isImageSearchNoHits = false
                }
                if case .image(let imageSource) = state.source {
                    guard state.loadingState != .loading else { return .none }
                    state.loadingState = .loading
                    state.isImageSearchNoHits = false
                    state.pageNumber.resetPages()
                    state.skip.reset()
                    let host = state.setting.galleryHost
                    return .run { send in
                        let result = await Result.Swift::init { () async throws(AppError) in
                            try await galleryClient.fetchImageSearchGalleries(host, imageSource.resultURL)
                        }
                        await send(.fetchGalleriesDone(result))
                    }
                    .cancellable(id: CancelID.fetchGalleries)
                }

                // The performed keyword is what the host records into search history: an explicit
                // keyword when provided, otherwise the current `lastKeyword`. Emit it even when a
                // fetch is already in flight, matching the previous host-observes-every-fetch behavior.
                let historyEffect: Effect<Action> = .send(.delegate(.searchPerformed(keyword ?? state.lastKeyword)))
                guard state.loadingState != .loading else { return historyEffect }
                state.loadingState = .loading
                state.pageNumber.resetPages()
                state.skip.reset()
                let filter = state.searchFilter
                let host = state.setting.galleryHost
                return .merge(
                    historyEffect,
                    .run { [lastKeyword = state.lastKeyword] send in
                        let result = await Result.Swift::init { () async throws(AppError) in
                            try await galleryClient.fetchSearchGalleries(host, lastKeyword, filter)
                        }
                        await send(.fetchGalleriesDone(result))
                    }
                    .cancellable(id: CancelID.fetchGalleries)
                )

            case .fetchGalleriesDone(let result):
                state.loadingState = .idle
                let searchPerformed: Effect<Action>
                if state.source.is(\.image) {
                    searchPerformed = .none
                } else {
                    // The performed-search signal is emitted here, at fetch completion — the only point
                    // the result count is known. The fetch-request case emits nothing, so a search is
                    // counted exactly once and retries never double-count (T-14-13). The keyword is
                    // reduced to a SearchShape at the call site and never forwarded; only its word-count
                    // bucket, tag-syntax flag and exact length cross the boundary (D-06/D-07/D-08).
                    let resultCount: Int = switch result {
                    case .success(let response): response.galleries.count
                    case .failure: 0
                    }
                    searchPerformed = Effect<Action>.run(operation: { [keyword = state.lastKeyword] _ in
                        analyticsClient.send(.searchPerformed(
                            shape: SearchShape(keyword: keyword),
                            resultCount: CountBucket(count: resultCount)
                        ))
                    })
                }
                switch result {
                case .success(let response):
                    GalleryFavoritesReducer.State.reconcileFetchedGalleries(
                        response.galleries,
                        didLogin: cookieClient.didLogin,
                        into: state.favorites.$favoriteMarks
                    )
                    state.isSignedIn = cookieClient.didLogin
                    // The page's cursor is kept even when the page is empty, since the next page is fetched from it.
                    state.pageNumber = response.pageNumber
                    state.dateSeekNavigation = response.dateSeekNavigation
                    state.galleries = response.galleries
                    return .merge(searchPerformed, Self.settleFirstPage(&state))
                case .failure(let error):
                    state.loadingState = .failed(error)
                }
                return searchPerformed

            case .fetchMoreGalleries:
                guard state.footerLoadingState != .loading, !state.skip.isCapped,
                      let cursor = state.pageNumber.nextCursor
                else { return .none }
                state.footerLoadingState = .loading
                let filter = state.searchFilter
                let host = state.setting.galleryHost
                let source = state.source
                return .run { [lastKeyword = state.lastKeyword] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        switch source {
                        case .keyword:
                            try await galleryClient.fetchMoreSearchGalleries(host, lastKeyword, filter, cursor)
                        case .image(let imageSource):
                            try await galleryClient.fetchMoreImageSearchGalleries(
                                host,
                                imageSource.resultURL,
                                cursor
                            )
                        }
                    }
                    await send(.fetchMoreGalleriesDone(result))
                }
                .cancellable(id: CancelID.fetchMoreGalleries)

            case .fetchMoreGalleriesDone(let result):
                state.footerLoadingState = .idle
                switch result {
                case .success(let response):
                    GalleryFavoritesReducer.State.reconcileFetchedGalleries(
                        response.galleries,
                        didLogin: cookieClient.didLogin,
                        into: state.favorites.$favoriteMarks
                    )
                    state.isSignedIn = cookieClient.didLogin
                    let previous = state.pageNumber
                    state.pageNumber = response.pageNumber
                    state.dateSeekNavigation = response.dateSeekNavigation
                    let addedCount = state.galleries.appendNew(response.galleries)
                    let addedGalleries = Array(state.galleries.suffix(addedCount))
                    let step = state.skip.nextPage(
                        addedRawCount: addedCount,
                        addedVisibleCount: state.siteListFilter.visible(addedGalleries).count,
                        pageNumber: response.pageNumber,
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

            case .observeDownloads:
                return .run { send in
                    for await downloads in downloadClient.observeDownloads() {
                        await send(.observeDownloadsDone(downloads))
                    }
                }
                .cancellable(id: CancelID.observeDownloads, cancelInFlight: true)

            case .observeDownloadsDone(let downloads):
                state.downloadBadges = Dictionary(
                    uniqueKeysWithValues: downloads.map({ ($0.gid, $0.badge) })
                )
                return .none

            case .destination(.presented(.dateSeek(.delegate(.performSeek(let url))))):
                guard state.loadingState != .loading else { return .none }
                state.loadingState = .loading
                state.footerLoadingState = .idle
                state.pageNumber.resetPages()
                state.skip.reset()
                let host = state.setting.galleryHost
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await galleryClient.fetchDateSeekGalleries(host, url)
                    }
                    await send(.performDateSeekDone(result))
                }
                .cancellable(id: CancelID.fetchDateSeekGalleries)

            case .performDateSeekDone(let result):
                state.loadingState = .idle
                switch result {
                case .success(let response):
                    let galleries = response.galleries
                    GalleryFavoritesReducer.State.reconcileFetchedGalleries(
                        galleries,
                        didLogin: cookieClient.didLogin,
                        into: state.favorites.$favoriteMarks
                    )
                    guard !galleries.isEmpty else {
                        state.loadingState = .failed(.notFound)
                        return .none
                    }
                    state.isSignedIn = cookieClient.didLogin
                    state.pageNumber = response.pageNumber
                    state.dateSeekNavigation = response.dateSeekNavigation
                    state.galleries = galleries
                    return Self.settleFirstPage(&state)
                case .failure(let error):
                    state.loadingState = .failed(error)
                }
                return .none

            case .destination:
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
        .haptics(
            unwrapping: \.destination,
            case: \.dateSeek,
            hapticsClient: hapticsClient
        )
        .haptics(
            unwrapping: \.destination,
            case: \.imageSearch,
            hapticsClient: hapticsClient
        )
        .ifLet(\.$destination, action: \.destination)
        .signalsErrors(of: \.loadingState.failed, on: .search)
        .signalsErrors(of: \.footerLoadingState.failed, on: .search)
    }

    private static func settleFirstPage(_ state: inout State) -> Effect<Action> {
        let step = state.skip.firstPage(
            rawCount: state.galleries.count,
            visibleCount: state.visibleGalleries.count,
            pageNumber: state.pageNumber
        )
        switch step {
        case .siteEmpty:
            if state.source.is(\.image), !state.pageNumber.hasNextPage() {
                state.isImageSearchNoHits = true
                return .none
            }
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

extension SearchReducer.Destination.State: Equatable, Sendable {}
