import AnalyticsClient
public import AppModels
public import AppTools
public import ComposableArchitecture
public import FiltersFeature
import GalleryClient
import GalleryFeature
import HapticsClient
public import QuickSearchFeature
public import ReadingFeature
public import Sharing

@Reducer
public struct SearchRootReducer: Sendable {
    private enum CancelID {
        case fetchHistoryGalleries
    }

    @CasePathable
    public enum Delegate: Equatable, Sendable {
        /// Asks the app root to open a gallery's detail. The root knows the window's size classes,
        /// so it decides between a modal and `pushGalleryDetail` back to this host.
        case openGalleryDetail(Gallery)
        case openHeroGalleryDetail(Gallery, heroOrigin: GalleryHeroID)
        case openMacReader(ReadingReducer.State)
        case openLogin
    }

    @Reducer
    public enum Destination {
        case filters(FiltersReducer)
        case quickSearch(QuickSearchReducer)
        case imageSearch(ImageSearchReducer)
    }

    @ObservableState
    public struct State: Equatable {
        public var path = StackState<SearchPath.State>()
        @Presents public var destination: Destination.State?
        public var keyword = ""
        public var historyGalleries = [Gallery]()

        // Shared with pushed Search screens, the QuickSearch editor and History. All mutations
        // update the persisted collections directly, so other surfaces observe the same records.
        @Shared(.historyKeywords) public var historyKeywords: [String]
        @Shared(.savedSearches) public var savedSearches: [SavedSearch]
        @Shared(.galleryHistory) public var galleryHistory: [GalleryHistoryEntry]
        @SharedReader(.tagTranslator) public var tagTranslator: TagTranslator
        @SharedReader(.setting) public var setting: Setting

        public init() {}

        mutating func appendHistoryKeywords(_ keywords: [String]) {
            guard !keywords.isEmpty else { return }
            var historyKeywords = historyKeywords

            keywords.forEach { keyword in
                guard !keyword.isEmpty else { return }
                if let index = historyKeywords.firstIndex(where: {
                    $0.caseInsensitiveEqualsTo(keyword)
                }) {
                    if historyKeywords.last != keyword {
                        historyKeywords.remove(at: index)
                        historyKeywords.append(keyword)
                    }
                } else {
                    historyKeywords.append(keyword)
                    let overflow = historyKeywords.count - 20
                    if overflow > 0 {
                        historyKeywords = Array(
                            historyKeywords.dropFirst(overflow)
                        )
                    }
                }
            }
            $historyKeywords.withLock({ $0 = historyKeywords })
        }

        mutating func removeHistoryKeyword(_ keyword: String) {
            $historyKeywords.withLock { $0.removeAll { $0 == keyword } }
        }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case onPresented
        case delegate(Delegate)
        case pushSearch
        case galleryTapped(Gallery)
        case galleryHeroTapped(Gallery, heroOrigin: GalleryHeroID)
        case pushGalleryDetail(Gallery)
        case pushHeroGalleryDetail(Gallery, heroOrigin: GalleryHeroID)
        case path(StackActionOf<SearchPath>)
        case setKeyword(String)
        case filtersButtonTapped
        case quickSearchButtonTapped
        case imageSearchButtonTapped
        case destination(PresentationAction<Destination.Action>)

        case appendHistoryKeyword(String)
        case removeHistoryKeyword(String)
        case removeAllHistoryKeywords
        case removeAllHistoryGalleries
        case fetchHistoryGalleries
        case fetchHistoryGalleriesDone(Result<[Gallery], AppError>)
    }

    @Dependency(\.analyticsClient) private var analyticsClient
    @Dependency(\.galleryClient) private var galleryClient
    @Dependency(\.hapticsClient) private var hapticsClient

    public init() {}

    public var body: some Reducer<State, Action> {
        BindingReducer()

        Reduce { state, action in
            switch action {
            case .binding:
                return .none

            // Presentation-driven lifecycle: Search is a tab root that outlives any single visit, so
            // the app reducer sends this when the Search tab becomes the active one — replacing the
            // former view `onAppear`. `fetchHistoryGalleries` carries its own unchanged-gids guard,
            // so re-activating the tab re-downloads nothing.
            case .onPresented:
                return .send(.fetchHistoryGalleries)

            case .pushSearch:
                // Pushing the results screen is what starts its search, the reducer-side replacement
                // for the former view `onAppear`. A `nil` id means the push was deduped.
                guard let id = state.path.appendGuardingDuplicate(
                    .search(.init(keyword: state.keyword))
                ) else { return .none }
                return .send(.path(.element(id: id, action: .search(.onPresented))))

            case .galleryTapped(let gallery),
                 let .path(.element(id: _, action: .search(.delegate(.pushGallery(gallery))))):
                // No analytics here: the app root answers with a push (`.pushGalleryDetail`, counted
                // there) or a modal (counted by the app-root `presentGalleryDetail`); emitting at the
                // tap would double-count one open across the two routes (T-14-13).
                return .send(.delegate(.openGalleryDetail(gallery)))

            case .galleryHeroTapped(let gallery, let heroOrigin),
                 let .path(.element(id: _, action: .search(.delegate(.pushHeroGallery(gallery, heroOrigin))))):
                return .send(.delegate(.openHeroGalleryDetail(gallery, heroOrigin: heroOrigin)))

            case .pushGalleryDetail(let gallery):
                return pushGalleryDetail(gallery, heroOrigin: nil, state: &state)

            case .pushHeroGalleryDetail(let gallery, let heroOrigin):
                return pushGalleryDetail(gallery, heroOrigin: heroOrigin, state: &state)

            case let .path(.element(id: _, action: .search(.delegate(.openMacReader(readingState))))):
                return .send(.delegate(.openMacReader(readingState)))

            case .path(.element(id: _, action: .search(.delegate(.openLogin)))):
                return .send(.delegate(.openLogin))

            case .delegate:
                return .none

            case let .path(.element(id: _, action: .search(.delegate(.searchPerformed(keyword))))):
                // Deliberately emits no analytics signal. This is the persistence path for the raw
                // keyword; the performed-search signal is emitted once at SearchReducer's fetch
                // completion as a reduced SearchShape, never here. Do not add an emission (D-06).
                state.appendHistoryKeywords([keyword])
                return .none

            // A vote's answer goes to the detail's own copy of the comment, with no fetch of the whole detail.
            case let .path(.element(
                id: _, action: .gallery(.comments(.delegate(.commentVoted(gid, commentID, score, vote))))
            )):
                guard let id = state.path.galleryDetailID(forGID: gid) else { return .none }
                return .send(.path(.element(id: id, action: .gallery(.gallery(
                    .applyCommentVote(commentID: commentID, score: score, vote: vote)
                )))))

            case let .path(.element(id: _, action: .gallery(.comments(.delegate(.performedCommentAction(gid)))))):
                guard let id = state.path.galleryDetailID(forGID: gid) else { return .none }
                return .send(.path(.element(id: id, action: .gallery(.gallery(.fetchGalleryDetail)))))

            case let .path(.element(id: _, action: .gallery(galleryAction))):
                if let readingState = GalleryNavigation.macReaderState(for: galleryAction) {
                    return .send(.delegate(.openMacReader(readingState)))
                }
                if GalleryNavigation.requestsLogin(for: galleryAction) {
                    return .send(.delegate(.openLogin))
                }
                guard let next = GalleryNavigation.nextScreen(for: galleryAction) else { return .none }
                return GalleryNavigation.presentationEffect(
                    id: state.path.appendGuardingDuplicate(.gallery(next)),
                    screen: next,
                    embed: { .path(.element(id: $0, action: .gallery($1))) }
                )

            case .path:
                return .none

            case .setKeyword(let keyword):
                state.keyword = keyword
                return .none

            case .filtersButtonTapped:
                state.destination = .filters(FiltersReducer.State())
                // Presenting the sheet loads the persisted filters into it, replacing the form's
                // former `onAppear`. Every screen that presents Filters must send this.
                // Records that the filter panel was opened from the Search-root surface (D-14).
                return .merge(
                    .send(.destination(.presented(.filters(.fetchFilters)))),
                    .run(operation: { _ in analyticsClient.send(.filterPanelOpened(.searchRoot)) })
                )

            case .quickSearchButtonTapped:
                state.destination = .quickSearch(QuickSearchReducer.State())
                // Records that the quick-search panel was opened from the Search-root surface (D-14).
                return .run(operation: { _ in analyticsClient.send(.quickSearchPanelOpened(.searchRoot)) })

            case .imageSearchButtonTapped:
                state.destination = .imageSearch(ImageSearchReducer.State())
                return .send(.destination(.presented(.imageSearch(.onPresented))))

            case .destination(.presented(.imageSearch(.delegate(.completed(let session))))):
                state.destination = nil
                guard let id = state.path.appendGuardingDuplicate(
                    .search(.init(imageSession: session))
                ) else { return .none }
                return .send(.path(.element(id: id, action: .search(.onPresented))))

            case .destination(.presented(.imageSearch(.delegate(.openLogin)))):
                state.destination = nil
                return .send(.delegate(.openLogin))

            case .destination:
                return .none

            case .appendHistoryKeyword(let keyword):
                // Deliberately emits no analytics signal despite carrying the raw keyword: this is a
                // persistence action, and the keyword must not cross the analytics boundary in any
                // form other than the SearchShape already emitted at fetch completion (D-06). A later
                // reader must not add an emission here for completeness.
                state.appendHistoryKeywords([keyword])
                return .none

            case .removeHistoryKeyword(let keyword):
                state.removeHistoryKeyword(keyword)
                return .none

            case .removeAllHistoryKeywords:
                state.$historyKeywords.withLock({ $0.removeAll() })
                return .none

            case .removeAllHistoryGalleries:
                // Match History's clear action: the persisted entries also hold resume positions.
                state.$galleryHistory.withLock({ $0.removeAll() })
                state.historyGalleries = []
                return .cancel(id: CancelID.fetchHistoryGalleries)

            case .fetchHistoryGalleries:
                // "Recently seen" suggestions: the 10 most-recent history entries, metadata
                // refetched on demand since no gallery snapshot is persisted.
                let pairs = state.galleryHistory.prefix(10).map({ (gid: $0.gid, token: $0.token) })
                guard !pairs.isEmpty else {
                    state.historyGalleries = []
                    return .none
                }
                // Skip when the shown suggestions already reflect the 10 most-recent gids — a plain pop
                // back to the Search root shouldn't re-download identical metadata. `cancelInFlight`
                // stops rapid re-entry from stacking overlapping, last-writer-wins requests.
                guard pairs.map(\.gid) != state.historyGalleries.map(\.gid) else { return .none }
                let host = state.setting.galleryHost
                return .run { send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await galleryClient.fetchGalleriesMetadata(host, pairs)
                    }
                    await send(.fetchHistoryGalleriesDone(result))
                }
                .cancellable(id: CancelID.fetchHistoryGalleries, cancelInFlight: true)

            case .fetchHistoryGalleriesDone(let result):
                if case .success(let galleries) = result {
                    // A response already queued before clearing must not restore removed history.
                    let currentIDs = Set(state.galleryHistory.prefix(10).map(\.gid))
                    state.historyGalleries = galleries.filter({ currentIDs.contains($0.gid) })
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
            case: \.filters,
            hapticsClient: hapticsClient
        )
        .haptics(
            unwrapping: \.destination,
            case: \.imageSearch,
            hapticsClient: hapticsClient
        )
        .ifLet(\.$destination, action: \.destination)
        .forEach(\.path, action: \.path)
    }

    private func pushGalleryDetail(
        _ gallery: Gallery,
        heroOrigin: GalleryHeroID?,
        state: inout State
    ) -> Effect<Action> {
        let screen = GalleryPath.State.gallery(.init(gallery: gallery, heroOrigin: heroOrigin))
        return .merge(
            GalleryNavigation.presentationEffect(
                id: state.path.appendGuardingDuplicate(.gallery(screen)),
                screen: screen,
                embed: { .path(.element(id: $0, action: .gallery($1))) }
            ),
            // Same content-free derivation as the other four gallery-detail entry paths: a
            // closed `Category` plus exact per-namespace tag counts — no gid, token, title,
            // URL or tag text (D-06, D-09).
            //
            // Load-bearing because of the route split above: without it a search-originated
            // open is recorded from modal-sized windows only, so the metric is not merely
            // short but skewed by window size — worse than an absent one, since it still
            // looks complete.
            .run(operation: { _ in
                analyticsClient.send(.galleryDetailOpened(
                    category: gallery.category,
                    tagNamespaces: TagNamespaceCounts(tags: gallery.tags)
                ))
            })
        )
    }
}

extension SearchRootReducer.Destination.State: Equatable, Sendable {}
