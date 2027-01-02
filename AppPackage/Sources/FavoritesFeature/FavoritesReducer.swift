import AnalyticsClient
public import AppModels
public import AppTools
public import ComposableArchitecture
import CookieClient
public import DateSeekFeature
import DownloadClient
import GalleryClient
public import GalleryFeature
import HapticsClient
import IdentifiedCollections
public import NetworkingFeature
public import QuickSearchFeature
public import ReadingFeature
import SwiftUI

@Reducer
public struct FavoritesReducer: Sendable {
    @CasePathable
    public enum Delegate: Equatable, Sendable {
        /// Asks the app root to open a gallery's detail. The root knows the window's size classes,
        /// so it decides between a modal and `pushGalleryDetail` back to this host.
        case openGalleryDetail(Gallery)
        case openHeroGalleryDetail(Gallery, heroOrigin: GalleryHeroID)
        case openMacReader(ReadingReducer.State)
        case openLogin
    }

    private enum CancelID {
        case observeLogin
        case observeDownloads
    }

    public enum VoiceOverFocusTarget: Equatable, Sendable {
        case gallery(String)
        case empty
    }

    @Reducer
    public enum Destination {
        case quickSearch(QuickSearchReducer)
        case dateSeek(DateSeekReducer)
    }

    @ObservableState
    public struct State: Equatable {
        @SharedReader(.tagTranslator) public var tagTranslator: TagTranslator
        @SharedReader(.user) public var user: User
        @SharedReader(.setting) public var setting: Setting
        public var path = StackState<GalleryPath.State>()
        @Presents public var destination: Destination.State?
        public var reading = GalleryReadingReducer.State()
        public var favorites = GalleryFavoritesReducer.State()
        public var pendingVoiceOverFocus: VoiceOverFocusTarget?
        public var keyword = ""
        public var visibleGalleryID: String?
        /// The galleries chosen in select mode. It lives here, so a layout switch or a rotation keeps it.
        public var selection = GallerySelection()

        public var favoritesIndex = -1
        public var sortOrder: FavoritesSortOrder?

        public var rawGalleries = [Int: [Gallery]]()
        public var rawPageNumber = [Int: PageNumber]()
        public var rawDateSeekNavigation = [Int: DateSeekNavigation]()
        public var rawLoadingState = [Int: LoadingState]()
        public var rawFooterLoadingState = [Int: LoadingState]()
        public var downloadBadges = [String: DownloadBadge]()
        /// The categories whose last load succeeded with nothing in them: nothing saved there yet, which
        /// Favorites shows as its own empty state. A keyword search or a date-seek with no hits is "no
        /// results" instead and stays `.failed(.notFound)` (owner decision).
        public var emptyFavoritesIndices = Set<Int>()

        var galleries: [Gallery]? {
            rawGalleries[favoritesIndex]
        }
        var pageNumber: PageNumber? {
            rawPageNumber[favoritesIndex]
        }
        var dateSeekNavigation: DateSeekNavigation? {
            rawDateSeekNavigation[favoritesIndex]
        }
        public var loadingState: LoadingState? {
            rawLoadingState[favoritesIndex]
        }
        var footerLoadingState: LoadingState? {
            rawFooterLoadingState[favoritesIndex]
        }
        /// Whether the current category is loaded and has nothing saved in it.
        var isEmpty: Bool {
            loadingState == .idle && emptyFavoritesIndices.contains(favoritesIndex)
        }

        public init() {}
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case onPresented
        case loginSucceeded
        case signedOut
        case delegate(Delegate)
        case galleryTapped(Gallery)
        case galleryHeroTapped(Gallery, heroOrigin: GalleryHeroID)
        case reading(GalleryReadingReducer.Action)
        case favorites(GalleryFavoritesReducer.Action)
        case clearPendingVoiceOverFocus
        case externalFavoritesRemoved([String])
        case externalFavoritesMoved([String], slot: Int)
        case externalFavoriteAdded(slot: Int)
        case selectTapped
        case selectGalleryTapped(gid: String)
        case endSelection
        case moveSelectionTapped
        case removeSelectionTapped
        case toggleSelection(gid: String)
        case toggleSelectAll
        case selectGallery(gid: String, modifier: MacGridSelectionModifier)
        case selectAllVisible
        case updateMarqueeSelection(
            intersectingGIDs: Set<String>,
            baseSelection: Set<String>,
            modifier: MacGridSelectionModifier
        )
        case pushGalleryDetail(Gallery)
        case pushHeroGalleryDetail(Gallery, heroOrigin: GalleryHeroID)
        case path(StackActionOf<GalleryPath>)
        case setFavoritesIndex(Int)
        case selectSortOrder(FavoritesSortOrder?)
        case quickSearchButtonTapped
        case dateSeekButtonTapped(DateSeekNavigation)
        case destination(PresentationAction<Destination.Action>)
        case onNotLoginViewButtonTapped

        case fetchGalleries(keyword: String? = nil, sortOrder: FavoritesSortOrder? = nil)
        case fetchGalleriesDone(index: Int, keyword: String, result: Result<FavoritesGalleriesResult, AppError>)
        case fetchMoreGalleries
        case fetchMoreGalleriesDone(index: Int, result: Result<FavoritesGalleriesResult, AppError>)
        case observeDownloads
        case observeDownloadsDone([DownloadedGallery])
        case performDateSeekDone(index: Int, result: Result<GalleriesResult, AppError>)
    }

    @Dependency(\.analyticsClient) private var analyticsClient
    @Dependency(\.cookieClient) private var cookieClient
    @Dependency(\.downloadClient) private var downloadClient
    @Dependency(\.galleryClient) private var galleryClient
    @Dependency(\.hapticsClient) private var hapticsClient

    public init() {}

    public var body: some Reducer<State, Action> {
        BindingReducer()
            // The iPad keeps its search field while selecting, and editing the query there ends select mode (G-12).
            .onChange(of: \.keyword) { _, state in
                state.selection.end()
                return .none
            }
        Scope(\.reading, action: \.reading, GalleryReadingReducer.init)
        Scope(\.favorites, action: \.favorites, GalleryFavoritesReducer.init)

        Reduce { state, action in
            switch action {
            case .binding:
                return .none

            // Presentation-driven lifecycle: Favorites is a tab root that outlives any single
            // visit, so the app reducer sends this when the Favorites tab becomes the active one —
            // replacing the former view `onAppear`. The guards keep it idempotent across tab
            // switches, and a logged-out visit shows the sign-in overlay without fetching, exactly
            // as the view's `didLogin` check did.
            case .onPresented:
                // Subscribe before returning the effect so a login during presentation is buffered.
                let changes = cookieClient.cookiesDidChange()
                let initiallyLoggedIn = cookieClient.didLogin
                let observeLogin: Effect<Action> = .run { send in
                    var wasLoggedIn = initiallyLoggedIn
                    for await _ in changes {
                        let isLoggedIn = cookieClient.didLogin
                        if !wasLoggedIn && isLoggedIn {
                            await send(.loginSucceeded)
                        } else if wasLoggedIn && !isLoggedIn {
                            await send(.signedOut)
                        }
                        wasLoggedIn = isLoggedIn
                    }
                }
                .cancellable(id: CancelID.observeLogin, cancelInFlight: true)
                guard state.galleries?.isEmpty != false, initiallyLoggedIn else {
                    return .merge(observeLogin, .send(.observeDownloads))
                }
                return .merge(observeLogin, .send(.observeDownloads), .send(.fetchGalleries()))

            case .loginSucceeded:
                guard state.galleries?.isEmpty != false else { return .none }
                return .send(.fetchGalleries())

            // The chosen galleries were the account's, so signing out leaves them behind (D-09).
            case .signedOut:
                state.selection.end()
                return .none

            case .selectTapped:
                guard cookieClient.didLogin, state.galleries?.isEmpty == false else { return .none }
                state.reading.cancelOpening()
                state.selection.begin()
                return .none

            // A gallery's own Select starts select mode with that gallery chosen.
            case .selectGalleryTapped(let gid):
                let visibleIDs = (state.galleries ?? []).map(\.id)
                guard !state.selection.isActive, cookieClient.didLogin, visibleIDs.contains(gid) else { return .none }
                state.reading.cancelOpening()
                state.selection.begin()
                state.selection.toggle(id: gid, visibleIDs: visibleIDs)
                return .none

            case .endSelection:
                state.selection.end()
                return .none

            case .toggleSelection(let gid):
                guard state.selection.isActive else { return .none }
                state.selection.toggle(id: gid, visibleIDs: (state.galleries ?? []).map(\.id))
                return .none

            case .toggleSelectAll:
                guard state.selection.isActive else { return .none }
                state.selection.toggleAll(visibleIDs: (state.galleries ?? []).map(\.id))
                return .none

            case .selectGallery(let gid, let modifier):
                let result = MacGridSelection.applyClick(
                    id: gid,
                    visibleIDs: (state.galleries ?? []).map(\.id),
                    currentSelection: state.selection.selectedIDs,
                    anchorID: state.selection.anchorID,
                    modifier: modifier
                )
                state.selection.selectedIDs = result.selectedIDs
                state.selection.anchorID = result.anchorID
                return .none

            case .selectAllVisible:
                state.selection.selectAll(visibleIDs: (state.galleries ?? []).map(\.id))
                return .none

            case .updateMarqueeSelection(let intersectingGIDs, let baseSelection, let modifier):
                state.selection.selectedIDs = MacGridSelection.applyMarquee(
                    intersectingIDs: intersectingGIDs,
                    baseSelection: baseSelection,
                    visibleIDs: (state.galleries ?? []).map(\.id),
                    modifier: modifier
                )
                return .none

            case .moveSelectionTapped:
                let galleries = galleriesToActOn(state)
                guard !galleries.isEmpty else { return .none }
                return .send(.favorites(.openSelectionCategoryPicker(galleries)))

            case .removeSelectionTapped:
                let galleries = galleriesToActOn(state)
                guard !galleries.isEmpty else { return .none }
                return .send(.favorites(.openRemoveConfirmation(gids: galleries.map(\.gid))))

            case .galleryTapped(let gallery):
                state.reading.cancelOpening()
                return .send(.delegate(.openGalleryDetail(gallery)))

            case .galleryHeroTapped(let gallery, let heroOrigin):
                state.reading.cancelOpening()
                return .send(.delegate(.openHeroGalleryDetail(gallery, heroOrigin: heroOrigin)))

            case .pushGalleryDetail(let gallery):
                return pushGalleryDetail(gallery, heroOrigin: nil, state: &state)

            case .pushHeroGalleryDetail(let gallery, let heroOrigin):
                return pushGalleryDetail(gallery, heroOrigin: heroOrigin, state: &state)

            case .reading(.delegate(.openMacReader(let readingState))):
                return .send(.delegate(.openMacReader(readingState)))

            case .delegate:
                return .none

            case .clearPendingVoiceOverFocus:
                state.pendingVoiceOverFocus = nil
                return .none

            case .favorites(.delegate(.didRemove(let gids))):
                endSelection(ifDoneWith: gids, state: &state)
                return applyRemovedFavorites(gids: gids, recordFocus: true, state: &state)

            case .favorites(.delegate(.didMove(let gids, let slot))):
                endSelection(ifDoneWith: gids, state: &state)
                return applyMovedFavorites(gids: gids, slot: slot, recordFocus: true, state: &state)

            case .favorites(.delegate(.didAdd(_, let slot))):
                applyAddedFavorite(slot: slot, state: &state)
                return .none

            case .favorites:
                return .none

            case .externalFavoritesRemoved(let gids):
                return applyRemovedFavorites(gids: gids, recordFocus: false, state: &state)

            case .externalFavoritesMoved(let gids, let slot):
                return applyMovedFavorites(gids: gids, slot: slot, recordFocus: false, state: &state)

            case .externalFavoriteAdded(let slot):
                applyAddedFavorite(slot: slot, state: &state)
                return .none

            // A vote's answer goes to the detail's own copy of the comment, with no fetch of the whole detail.
            case let .path(.element(id: _, action: .comments(.delegate(.commentVoted(gid, commentID, score, vote))))):
                guard let id = state.path.galleryID(forGID: gid) else { return .none }
                return .send(.path(.element(id: id, action: .gallery(
                    .applyCommentVote(commentID: commentID, score: score, vote: vote)
                ))))

            case let .path(.element(id: _, action: .comments(.delegate(.performedCommentAction(gid))))):
                guard let id = state.path.galleryID(forGID: gid) else { return .none }
                return .send(.path(.element(id: id, action: .gallery(.fetchGalleryDetail))))

            case .path(.element(id: let id, action: .gallery(.unfavorGalleryDone(.success)))):
                guard case .gallery(let galleryState) = state.path[id: id] else { return .none }
                return applyRemovedFavorites(gids: [galleryState.gid], recordFocus: false, state: &state)

            case .path(.element(id: let id, action: .gallery(.changeFavoriteCategoryDone(.success, let favIndex)))):
                guard case .gallery(let galleryState) = state.path[id: id] else { return .none }
                return applyMovedFavorites(gids: [galleryState.gid], slot: favIndex, recordFocus: false, state: &state)

            case .path(.element(id: _, action: .gallery(.favorGalleryDone(.success, let favIndex)))):
                applyAddedFavorite(slot: favIndex, state: &state)
                return .none

            case .path(.element(id: _, action: .gallerySearch(.favorites(.delegate(.didRemove(let gids)))))):
                return applyRemovedFavorites(gids: gids, recordFocus: false, state: &state)

            case .path(.element(
                id: _, action: .gallerySearch(.favorites(.delegate(.didMove(let gids, let slot))))
            )):
                return applyMovedFavorites(gids: gids, slot: slot, recordFocus: false, state: &state)

            case .path(.element(id: _, action: .gallerySearch(.favorites(.delegate(.didAdd(_, let slot)))))):
                applyAddedFavorite(slot: slot, state: &state)
                return .none

            case let .path(.element(id: _, action: elementAction)):
                if let readingState = GalleryNavigation.macReaderState(for: elementAction) {
                    return .send(.delegate(.openMacReader(readingState)))
                }
                if GalleryNavigation.requestsLogin(for: elementAction) {
                    return .send(.delegate(.openLogin))
                }
                guard let next = GalleryNavigation.nextScreen(for: elementAction) else { return .none }
                return GalleryNavigation.presentationEffect(
                    id: state.path.appendGuardingDuplicate(next),
                    screen: next,
                    embed: { .path(.element(id: $0, action: $1)) }
                )

            case .path:
                return .none

            case .selectSortOrder(let order):
                guard let order, order != state.sortOrder else { return .none }
                // Another order reloads the list, so the chosen galleries are left behind (D-09).
                state.selection.end()
                // Selection reflects the server-confirmed order; failures keep the existing mark.
                return .send(.fetchGalleries(sortOrder: order))

            case .setFavoritesIndex(let index):
                guard index != state.favoritesIndex else { return .none }
                state.favoritesIndex = index
                state.reading.cancelOpening()
                // Another category shows other galleries; the chosen ones are left behind (D-09).
                state.selection.end()
                guard cookieClient.didLogin else { return .none }
                guard state.galleries?.isEmpty != false else { return .none }
                return .send(.fetchGalleries())

            case .quickSearchButtonTapped:
                state.destination = .quickSearch(QuickSearchReducer.State())
                // Records that the quick-search panel was opened from the Favorites surface (D-14).
                return .run(operation: { _ in analyticsClient.send(.quickSearchPanelOpened(.favorites)) })

            case .dateSeekButtonTapped(let navigation):
                state.destination = .dateSeek(.init(navigation: navigation))
                return .none

            case .onNotLoginViewButtonTapped:
                return .none

            case .fetchGalleries(let keyword, let sortOrder):
                if let keyword, keyword != state.keyword {
                    state.selection.end()
                }
                // A reload reads the first page alone, which would drop galleries chosen further down, so there is
                // none while selecting (G-14). Only iPhone and iPad have a select mode.
                guard !state.selection.isActive else { return .none }
                guard state.loadingState != .loading else { return .none }
                state.rawLoadingState[state.favoritesIndex] = .loading
                if let keyword = keyword {
                    state.keyword = keyword
                }
                if state.pageNumber == nil {
                    state.rawPageNumber[state.favoritesIndex] = PageNumber()
                } else {
                    state.rawPageNumber[state.favoritesIndex]?.resetPages()
                }
                let host = state.setting.galleryHost
                return .run { [index = state.favoritesIndex, keyword = state.keyword] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await galleryClient.fetchFavoritesGalleries(host, index, keyword, sortOrder)
                    }
                    await send(.fetchGalleriesDone(index: index, keyword: keyword, result: result))
                }

            case .fetchGalleriesDone(let targetFavIndex, let keyword, let result):
                state.rawLoadingState[targetFavIndex] = .idle
                state.emptyFavoritesIndices.remove(targetFavIndex)
                switch result {
                case .success(let fetchResult):
                    let pageNumber = fetchResult.pageNumber
                    let galleries = fetchResult.galleries
                    GalleryFavoritesReducer.State.reconcileFetchedGalleries(
                        galleries,
                        didLogin: true,
                        marksUnfavorited: false,
                        into: state.favorites.$favoriteMarks
                    )
                    // The page's cursor is kept even when the page is empty, since the next page is fetched from it.
                    state.rawPageNumber[targetFavIndex] = pageNumber
                    state.rawDateSeekNavigation[targetFavIndex] = fetchResult.dateSeekNavigation
                    state.rawGalleries[targetFavIndex] = galleries
                    guard !galleries.isEmpty else {
                        // A keyword search with no hits is "no results": the shared not-found error.
                        guard keyword.isEmpty else {
                            state.rawLoadingState[targetFavIndex] = .failed(.notFound)
                            return pageNumber.hasNextPage() ? .send(.fetchMoreGalleries) : .none
                        }
                        // Nothing saved in this category: its own empty state, not an error.
                        state.emptyFavoritesIndices.insert(targetFavIndex)
                        return .none
                    }
                    // A page whose order was not read keeps the order the server last confirmed.
                    if let sortOrder = fetchResult.sortOrder {
                        state.sortOrder = sortOrder
                    }
                    return .none
                case .failure(let error):
                    state.rawLoadingState[targetFavIndex] = .failed(error)
                }
                return .none

            case .fetchMoreGalleries:
                guard state.footerLoadingState != .loading,
                      let cursor = state.pageNumber?.nextCursor
                else { return .none }
                state.rawFooterLoadingState[state.favoritesIndex] = .loading
                let host = state.setting.galleryHost
                return .run { [index = state.favoritesIndex, keyword = state.keyword] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await galleryClient.fetchMoreFavoritesGalleries(host, index, cursor, keyword)
                    }
                    await send(.fetchMoreGalleriesDone(index: index, result: result))
                }

            case .fetchMoreGalleriesDone(let targetFavIndex, let result):
                state.rawFooterLoadingState[targetFavIndex] = .idle
                switch result {
                case .success(let fetchResult):
                    GalleryFavoritesReducer.State.reconcileFetchedGalleries(
                        fetchResult.galleries,
                        didLogin: true,
                        marksUnfavorited: false,
                        into: state.favorites.$favoriteMarks
                    )
                    let previous = state.rawPageNumber[targetFavIndex] ?? .init()
                    state.rawPageNumber[targetFavIndex] = fetchResult.pageNumber
                    state.rawDateSeekNavigation[targetFavIndex] = fetchResult.dateSeekNavigation
                    if let sortOrder = fetchResult.sortOrder {
                        state.sortOrder = sortOrder
                    }
                    if state.rawGalleries[targetFavIndex, default: []].appendNew(fetchResult.galleries) > 0 {
                        state.rawLoadingState[targetFavIndex] = .idle
                        state.emptyFavoritesIndices.remove(targetFavIndex)
                        return .none
                    }
                    // Nothing new leaves the last gallery where it was, so no scroll will ask again: go on from here.
                    if fetchResult.pageNumber.advances(from: previous) {
                        return .send(.fetchMoreGalleries)
                    }
                    if state.rawGalleries[targetFavIndex]?.isEmpty == true, !fetchResult.pageNumber.hasNextPage() {
                        if state.keyword.isEmpty {
                            state.emptyFavoritesIndices.insert(targetFavIndex)
                        } else {
                            state.rawLoadingState[targetFavIndex] = .failed(.notFound)
                        }
                    }
                    return .none

                case .failure(let error):
                    state.rawFooterLoadingState[targetFavIndex] = .failed(error)
                }
                return .none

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
                state.rawLoadingState[state.favoritesIndex] = .loading
                state.rawFooterLoadingState[state.favoritesIndex] = .idle
                state.rawPageNumber[state.favoritesIndex]?.resetPages()
                let host = state.setting.galleryHost
                return .run { [index = state.favoritesIndex] send in
                    let result = await Result.Swift::init { () async throws(AppError) in
                        try await galleryClient.fetchDateSeekGalleries(host, url)
                    }
                    await send(.performDateSeekDone(index: index, result: result))
                }

            case .performDateSeekDone(let targetFavIndex, let result):
                state.rawLoadingState[targetFavIndex] = .idle
                state.emptyFavoritesIndices.remove(targetFavIndex)
                switch result {
                case .success(let response):
                    let galleries = response.galleries
                    GalleryFavoritesReducer.State.reconcileFetchedGalleries(
                        galleries,
                        didLogin: true,
                        marksUnfavorited: false,
                        into: state.favorites.$favoriteMarks
                    )
                    guard !galleries.isEmpty else {
                        state.rawLoadingState[targetFavIndex] = .failed(.notFound)
                        return .none
                    }
                    state.rawPageNumber[targetFavIndex] = response.pageNumber
                    state.rawDateSeekNavigation[targetFavIndex] = response.dateSeekNavigation
                    state.rawGalleries[targetFavIndex] = galleries
                    return .none
                case .failure(let error):
                    state.rawLoadingState[targetFavIndex] = .failed(error)
                }
                return .none

            case .destination, .reading:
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
            case: \.dateSeek,
            hapticsClient: hapticsClient
        )
        .ifLet(\.$destination, action: \.destination)
        .forEach(\.path, action: \.path)
        .signalsErrors(of: \.rawLoadingState, on: .favorites)
        .signalsErrors(of: \.rawFooterLoadingState, on: .favorites)

        // A gallery that is no longer loaded leaves the selection, however it left the list.
        Reduce { state, _ in
            if let galleries = state.galleries,
               state.selection.isActive || !state.selection.selectedIDs.isEmpty || state.selection.anchorID != nil {
                state.selection.prune(loadedIDs: galleries.map(\.id))
            }
            return .none
        }
    }
}

extension FavoritesReducer.Destination.State: Equatable, Sendable {}

// MARK: - Favorites Cache Mutation & Focus Restoration
private extension FavoritesReducer {
    /// The chosen galleries in the list's order, for Move and Remove: none while nothing is chosen or one of the two
    /// still runs.
    func galleriesToActOn(_ state: State) -> [Gallery] {
        guard state.selection.isActive, state.favorites.selectionRequest == nil else { return [] }
        return (state.galleries ?? []).filter({ state.selection.selectedIDs.contains($0.gid) })
    }

    /// Move and Remove end select mode once they succeeded for every chosen gallery (G-02).
    func endSelection(ifDoneWith gids: [String], state: inout State) {
        let chosen = state.selection.selectedIDs
        if state.selection.isActive, !chosen.isEmpty, chosen.isSubset(of: gids) {
            state.selection.end()
        }
    }

    func nextFocusTarget(
        removing gids: Set<String>,
        from galleries: [Gallery]
    ) -> VoiceOverFocusTarget? {
        guard let firstRemovedIndex = galleries.firstIndex(where: { gids.contains($0.gid) }) else {
            return nil
        }
        let remaining = galleries.filter({ !gids.contains($0.gid) })
        guard !remaining.isEmpty else { return .empty }
        if let next = remaining.dropFirst(firstRemovedIndex).first {
            return .gallery(next.id)
        }
        return remaining.last.map({ .gallery($0.id) })
    }

    func applyRemovedFavorites(
        gids: [String],
        recordFocus: Bool,
        state: inout State
    ) -> Effect<Action> {
        let removedSet = Set(gids)
        guard !removedSet.isEmpty else { return .none }
        if recordFocus {
            state.pendingVoiceOverFocus = nextFocusTarget(
                removing: removedSet,
                from: state.galleries ?? []
            )
        }
        for category in Array(state.rawGalleries.keys) {
            guard let existing = state.rawGalleries[category] else { continue }
            let filtered = existing.filter({ !removedSet.contains($0.gid) })
            guard filtered.count != existing.count else { continue }
            state.rawGalleries[category] = filtered
            if filtered.isEmpty, state.rawPageNumber[category]?.hasNextPage() != true {
                if state.keyword.isEmpty {
                    state.emptyFavoritesIndices.insert(category)
                } else {
                    state.rawLoadingState[category] = .failed(.notFound)
                }
            }
        }
        if state.rawGalleries[state.favoritesIndex]?.isEmpty == true,
           state.rawPageNumber[state.favoritesIndex]?.hasNextPage() == true {
            return .send(.fetchMoreGalleries)
        }
        return .none
    }

    func applyMovedFavorites(
        gids: [String],
        slot targetSlot: Int,
        recordFocus: Bool,
        state: inout State
    ) -> Effect<Action> {
        let movedSet = Set(gids)
        guard !movedSet.isEmpty, (0...9).contains(targetSlot) else { return .none }
        if recordFocus, state.favoritesIndex != -1, state.favoritesIndex != targetSlot {
            state.pendingVoiceOverFocus = nextFocusTarget(
                removing: movedSet,
                from: state.galleries ?? []
            )
        }
        if let allGalleries = state.rawGalleries[-1] {
            let targetName = state.user.getFavoriteCategory(index: targetSlot)
            state.rawGalleries[-1] = allGalleries.map { gallery in
                guard movedSet.contains(gallery.gid) else { return gallery }
                var updated = gallery
                updated.favoriteTagIndex = targetSlot
                updated.favoriteTagName = targetName
                return updated
            }
        }
        for category in Array(state.rawGalleries.keys) where (0...9).contains(category) && category != targetSlot {
            guard let existing = state.rawGalleries[category] else { continue }
            let filtered = existing.filter({ !movedSet.contains($0.gid) })
            guard filtered.count != existing.count else { continue }
            state.rawGalleries[category] = filtered
            if filtered.isEmpty, state.rawPageNumber[category]?.hasNextPage() != true {
                if state.keyword.isEmpty {
                    state.emptyFavoritesIndices.insert(category)
                } else {
                    state.rawLoadingState[category] = .failed(.notFound)
                }
            }
        }
        invalidateCategoryCache(targetSlot, state: &state)
        if state.favoritesIndex != -1,
           state.favoritesIndex != targetSlot,
           state.rawGalleries[state.favoritesIndex]?.isEmpty == true,
           state.rawPageNumber[state.favoritesIndex]?.hasNextPage() == true {
            return .send(.fetchMoreGalleries)
        }
        return .none
    }

    func applyAddedFavorite(slot targetSlot: Int, state: inout State) {
        invalidateCategoryCache(-1, state: &state)
        if (0...9).contains(targetSlot) {
            invalidateCategoryCache(targetSlot, state: &state)
        }
    }

    private func pushGalleryDetail(
        _ gallery: Gallery,
        heroOrigin: GalleryHeroID?,
        state: inout State
    ) -> Effect<Action> {
        let screen = GalleryPath.State.gallery(.init(gallery: gallery, heroOrigin: heroOrigin))
        return .merge(
            GalleryNavigation.presentationEffect(
                id: state.path.appendGuardingDuplicate(screen),
                screen: screen,
                embed: { .path(.element(id: $0, action: $1)) }
            ),
            // Same content-free derivation as the other four gallery-detail entry paths: a
            // closed `Category` plus exact per-namespace tag counts — no gid, token, title,
            // URL or tag text (D-06, D-09).
            .run(operation: { _ in
                analyticsClient.send(.galleryDetailOpened(
                    category: gallery.category,
                    tagNamespaces: TagNamespaceCounts(tags: gallery.tags)
                ))
            })
        )
    }

    func invalidateCategoryCache(_ index: Int, state: inout State) {
        state.rawGalleries.removeValue(forKey: index)
        state.rawPageNumber.removeValue(forKey: index)
        state.rawDateSeekNavigation.removeValue(forKey: index)
        state.rawLoadingState.removeValue(forKey: index)
        state.rawFooterLoadingState.removeValue(forKey: index)
        state.emptyFavoritesIndices.remove(index)
    }
}
