import AnalyticsClient
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import DownloadsFeature
import FavoritesFeature
import GalleryFeature
import HapticsClient
import HomeFeature
import ReadingFeature
import SearchFeature
import SettingFeature

@Reducer
struct TabBarReducer {
    @ObservableState
    struct State: Equatable {
        var tabBarItemType: TabBarItemType = .home
        var macSidebarItem: MacSidebarItem = .home
    }

    enum Action: Equatable {
        case delegate(Delegate)
        case selectSettingInline
        case setTabBarItemType(TabBarItemType)
        case setMacSidebarItem(MacSidebarItem)
    }

    @CasePathable
    enum Delegate: Equatable {
        /// The Setting tab was chosen. The app root, which knows the window's size classes, either
        /// presents Setting as a sheet over the current tab or answers with `selectSettingInline`.
        case openSetting
    }

    var body: some Reducer<State, Action> {
        Reduce { state, action in
            switch action {
            case .delegate:
                return .none

            case .selectSettingInline:
                state.tabBarItemType = .setting
                return .none

            case .setTabBarItemType(.setting):
                return .send(.delegate(.openSetting))

            case .setTabBarItemType(let type):
                state.tabBarItemType = type
                switch type {
                case .home:
                    if ![.home, .frontPage, .popular, .watched, .toplists, .history].contains(state.macSidebarItem) {
                        state.macSidebarItem = .home
                    }
                case .search:
                    state.macSidebarItem = .search
                case .library:
                    if ![.favorites, .downloads].contains(state.macSidebarItem) {
                        state.macSidebarItem = .favorites
                    }
                case .setting:
                    break
                }
                return .none

            case .setMacSidebarItem(let item):
                state.macSidebarItem = item
                switch item {
                case .home, .frontPage, .popular, .watched, .toplists, .history:
                    state.tabBarItemType = .home
                case .search:
                    state.tabBarItemType = .search
                case .favorites, .downloads:
                    state.tabBarItemType = .library
                }
                return .none
            }
        }
    }
}

@Reducer
struct MacBrowseReducer {
    @CasePathable
    enum Delegate: Equatable, Sendable {
        case openMacReader(ReadingReducer.State)
        case openLogin
    }

    @ObservableState
    struct State: Equatable {
        var frontPage = FrontPageReducer.State()
        var frontPagePath = StackState<GalleryPath.State>()
        var popular = PopularReducer.State()
        var popularPath = StackState<GalleryPath.State>()
        var watched = WatchedReducer.State()
        var watchedPath = StackState<GalleryPath.State>()
        var toplists = ToplistsReducer.State()
        var toplistsPath = StackState<GalleryPath.State>()
        var history = HistoryReducer.State()
        var historyPath = StackState<GalleryPath.State>()

        var readingFlushActions: [Action] {
            var actions = [Action]()
            if let action = frontPage.reading.flushAction { actions.append(.frontPage(.reading(action))) }
            if let (id, action) = frontPagePath.topReadingFlush {
                actions.append(.frontPagePath(.element(id: id, action: action)))
            }
            if let action = popular.reading.flushAction { actions.append(.popular(.reading(action))) }
            if let (id, action) = popularPath.topReadingFlush {
                actions.append(.popularPath(.element(id: id, action: action)))
            }
            if let action = watched.reading.flushAction { actions.append(.watched(.reading(action))) }
            if let (id, action) = watchedPath.topReadingFlush {
                actions.append(.watchedPath(.element(id: id, action: action)))
            }
            if let action = toplists.reading.flushAction { actions.append(.toplists(.reading(action))) }
            if let (id, action) = toplistsPath.topReadingFlush {
                actions.append(.toplistsPath(.element(id: id, action: action)))
            }
            if let action = history.reading.flushAction { actions.append(.history(.reading(action))) }
            if let (id, action) = historyPath.topReadingFlush {
                actions.append(.historyPath(.element(id: id, action: action)))
            }
            return actions
        }
    }

    enum Action {
        case delegate(Delegate)
        case frontPage(FrontPageReducer.Action)
        case frontPagePath(StackActionOf<GalleryPath>)
        case popular(PopularReducer.Action)
        case popularPath(StackActionOf<GalleryPath>)
        case watched(WatchedReducer.Action)
        case watchedPath(StackActionOf<GalleryPath>)
        case toplists(ToplistsReducer.Action)
        case toplistsPath(StackActionOf<GalleryPath>)
        case history(HistoryReducer.Action)
        case historyPath(StackActionOf<GalleryPath>)
    }

    @Dependency(\.analyticsClient) private var analyticsClient

    var body: some Reducer<State, Action> {
        Scope(\.frontPage, action: \.frontPage, FrontPageReducer.init)
        Scope(\.popular, action: \.popular, PopularReducer.init)
        Scope(\.watched, action: \.watched, WatchedReducer.init)
        Scope(\.toplists, action: \.toplists, ToplistsReducer.init)
        Scope(\.history, action: \.history, HistoryReducer.init)

        Reduce { state, action in
            switch action {
            case let .frontPage(.delegate(.pushGallery(gallery))):
                pushGallery(
                    gallery,
                    heroOrigin: nil,
                    onto: &state.frontPagePath,
                    embed: { .frontPagePath(.element(id: $0, action: $1)) }
                )

            case let .frontPage(.delegate(.pushHeroGallery(gallery, origin))):
                pushGallery(
                    gallery,
                    heroOrigin: origin,
                    onto: &state.frontPagePath,
                    embed: { .frontPagePath(.element(id: $0, action: $1)) }
                )

            case let .popular(.delegate(.pushGallery(gallery))):
                pushGallery(
                    gallery,
                    heroOrigin: nil,
                    onto: &state.popularPath,
                    embed: { .popularPath(.element(id: $0, action: $1)) }
                )

            case let .popular(.delegate(.pushHeroGallery(gallery, origin))):
                pushGallery(
                    gallery,
                    heroOrigin: origin,
                    onto: &state.popularPath,
                    embed: { .popularPath(.element(id: $0, action: $1)) }
                )

            case let .watched(.delegate(.pushGallery(gallery))):
                pushGallery(
                    gallery,
                    heroOrigin: nil,
                    onto: &state.watchedPath,
                    embed: { .watchedPath(.element(id: $0, action: $1)) }
                )

            case let .watched(.delegate(.pushHeroGallery(gallery, origin))):
                pushGallery(
                    gallery,
                    heroOrigin: origin,
                    onto: &state.watchedPath,
                    embed: { .watchedPath(.element(id: $0, action: $1)) }
                )

            case let .toplists(.delegate(.pushGallery(gallery))):
                pushGallery(
                    gallery,
                    heroOrigin: nil,
                    onto: &state.toplistsPath,
                    embed: { .toplistsPath(.element(id: $0, action: $1)) }
                )

            case let .toplists(.delegate(.pushHeroGallery(gallery, origin))):
                pushGallery(
                    gallery,
                    heroOrigin: origin,
                    onto: &state.toplistsPath,
                    embed: { .toplistsPath(.element(id: $0, action: $1)) }
                )

            case let .history(.delegate(.pushGallery(gallery))):
                pushGallery(
                    gallery,
                    heroOrigin: nil,
                    onto: &state.historyPath,
                    embed: { .historyPath(.element(id: $0, action: $1)) }
                )

            case let .history(.delegate(.pushHeroGallery(gallery, origin))):
                pushGallery(
                    gallery,
                    heroOrigin: origin,
                    onto: &state.historyPath,
                    embed: { .historyPath(.element(id: $0, action: $1)) }
                )

            case let .frontPagePath(pathAction):
                handlePathAction(
                    pathAction,
                    path: &state.frontPagePath,
                    embed: { .frontPagePath(.element(id: $0, action: $1)) }
                )

            case let .popularPath(pathAction):
                handlePathAction(
                    pathAction,
                    path: &state.popularPath,
                    embed: { .popularPath(.element(id: $0, action: $1)) }
                )

            case let .watchedPath(pathAction):
                handlePathAction(
                    pathAction,
                    path: &state.watchedPath,
                    embed: { .watchedPath(.element(id: $0, action: $1)) }
                )

            case let .toplistsPath(pathAction):
                handlePathAction(
                    pathAction,
                    path: &state.toplistsPath,
                    embed: { .toplistsPath(.element(id: $0, action: $1)) }
                )

            case let .historyPath(pathAction):
                handlePathAction(
                    pathAction,
                    path: &state.historyPath,
                    embed: { .historyPath(.element(id: $0, action: $1)) }
                )

            case let .frontPage(.delegate(.openMacReader(readingState))),
                 let .popular(.delegate(.openMacReader(readingState))),
                 let .watched(.delegate(.openMacReader(readingState))),
                 let .toplists(.delegate(.openMacReader(readingState))),
                 let .history(.delegate(.openMacReader(readingState))):
                .send(.delegate(.openMacReader(readingState)))

            case .delegate, .frontPage, .popular, .watched, .toplists, .history:
                .none
            }
        }
        .forEach(\.frontPagePath, action: \.frontPagePath)
        .forEach(\.popularPath, action: \.popularPath)
        .forEach(\.watchedPath, action: \.watchedPath)
        .forEach(\.toplistsPath, action: \.toplistsPath)
        .forEach(\.historyPath, action: \.historyPath)
    }

    private func pushGallery(
        _ gallery: Gallery,
        heroOrigin: GalleryHeroID?,
        onto path: inout StackState<GalleryPath.State>,
        embed: (StackElementID, GalleryPath.Action) -> Action
    ) -> Effect<Action> {
        let screen = GalleryPath.State.gallery(.init(gallery: gallery, heroOrigin: heroOrigin))
        return .merge(
            GalleryNavigation.presentationEffect(
                id: path.appendGuardingDuplicate(screen),
                screen: screen,
                embed: embed
            ),
            .run(operation: { [analyticsClient] _ in
                analyticsClient.send(.galleryDetailOpened(
                    category: gallery.category,
                    tagNamespaces: TagNamespaceCounts(tags: gallery.tags)
                ))
            })
        )
    }

    private func handlePathAction(
        _ action: StackActionOf<GalleryPath>,
        path: inout StackState<GalleryPath.State>,
        embed: (StackElementID, GalleryPath.Action) -> Action
    ) -> Effect<Action> {
        switch action {
        case let .element(id: _, action: .comments(.delegate(.commentVoted(gid, commentID, score, vote)))):
            guard let id = path.galleryID(forGID: gid) else { return .none }
            return .send(embed(id, .gallery(.applyCommentVote(commentID: commentID, score: score, vote: vote))))

        case let .element(id: _, action: .comments(.delegate(.performedCommentAction(gid)))):
            guard let id = path.galleryID(forGID: gid) else { return .none }
            return .send(embed(id, .gallery(.fetchGalleryDetail)))

        case let .element(id: _, action: elementAction):
            if let readingState = GalleryNavigation.macReaderState(for: elementAction) {
                return .send(.delegate(.openMacReader(readingState)))
            }
            if GalleryNavigation.requestsLogin(for: elementAction) {
                return .send(.delegate(.openLogin))
            }
            guard let next = GalleryNavigation.nextScreen(for: elementAction) else { return .none }
            return GalleryNavigation.presentationEffect(
                id: path.appendGuardingDuplicate(next),
                screen: next,
                embed: embed
            )

        default:
            return .none
        }
    }
}

extension AppReducer {
    /// Flush actions for every reading session currently on top of a navigation host, so a background
    /// force-quit persists each reader's last debounced page. A reader is presented as a `.reading`
    /// destination of `.gallery`/`.previews` (elements of the gallery stacks), by a list screen's
    /// `GalleryReadingReducer`, or, for the Downloads tab and the modal detail, directly as a host
    /// destination. Any new host that can present a reader must be registered here.
    func readingFlushEffects(_ state: State) -> [Effect<Action>] {
        var effects: [Effect<Action>] = []

        // GalleryPath stacks whose top element presents a reader.
        if let action = state.presentationState.gallery?.readingFlushAction {
            effects.append(.send(.presentation(.gallery(.presented(action)))))
        }
        if let action = state.homeState.sheet?.readingFlushAction {
            effects.append(.send(.home(.sheet(.presented(action)))))
        }
        if let (id, action) = state.favoritesState.path.topReadingFlush {
            effects.append(.send(.favorites(.path(.element(id: id, action: action)))))
        }
        if let (id, action) = state.downloadsState.path.topReadingFlush {
            effects.append(.send(.downloads(.path(.element(id: id, action: action)))))
        }

        // Home / SearchRoot stack their list screens, each with its own list reader, and nest the
        // gallery stack under a `.gallery` element.
        if let id = state.homeState.path.ids.last,
           let action = state.homeState.path[id: id]?.readingFlushAction {
            effects.append(.send(.home(.path(.element(id: id, action: action)))))
        }
        if let id = state.searchRootState.path.ids.last,
           let action = state.searchRootState.path[id: id]?.readingFlushAction {
            effects.append(.send(.searchRoot(.path(.element(id: id, action: action)))))
        }

        // Settings nests the gallery stack under a `.gallery` element too: Detail Search opened from My Tags, and the
        // galleries it opens (quick 261126-wzj).
        if let id = state.settingState.path.ids.last,
           let action = state.settingState.path[id: id]?.readingFlushAction {
            effects.append(.send(.setting(.path(.element(id: id, action: action)))))
        }

        // Favorites' list reader and the Downloads tab present a reader directly.
        if let action = state.favoritesState.reading.flushAction {
            effects.append(.send(.favorites(.reading(action))))
        }
        if state.downloadsState.destination?.reading != nil {
            effects.append(.send(.downloads(.destination(.presented(.reading(.flushReadingProgress))))))
        }
        effects.append(contentsOf: state.macBrowseState.readingFlushActions.map({ .send(.macBrowse($0)) }))
        effects.append(contentsOf: macReaderFlushEffects(state))

        return effects
    }

    func handlePresentationDelegate(
        _ delegate: PresentationReducer.Delegate,
        state: inout State
    ) -> Effect<Action> {
        switch delegate {
        case let .pushDeepLinkGallery(gallery, deepLink):
            #if os(macOS)
            state.pendingMacWindowRequest = .mainWindow
            #endif
            let closeOverlay = closeActiveInWindowReaderEffect(state: &state)
            return .merge(
                closeOverlay,
                pushDeepLinkGallery(gallery, deepLink: deepLink, state: &state)
            )

        case .openErrorInfoWindow(let errorInfo):
            state.activeMacErrorInfo = errorInfo
            state.pendingMacWindowRequest = .errorInfo(errorInfo)
            return .none

        case .openNewDawnWindow(let greeting):
            state.activeMacNewDawn = greeting
            state.pendingMacWindowRequest = .newDawn(greeting)
            return .none

        case .openLogin:
            #if os(macOS)
            if !cookieClient.didLogin {
                state.pendingMacWindowRequest = .login
            }
            return .none
            #else
            return openAccountOrLoginEffect(state: state)
            #endif
        }
    }

    func opensSettingAsSheet(_ state: State) -> Bool {
        #if os(macOS) || os(visionOS)
        false
        #else
        state.windowSizeClasses?.presentsModally == true && state.tabBarState.tabBarItemType != .setting
        #endif
    }

    #if !os(macOS)
    func openAccountOrLoginEffect(state: State) -> Effect<Action> {
        var effects: [Effect<Action>] = [
            .run(operation: { _ in await hapticsClient.generateFeedback(.soft) }),
            .send(.tabBar(.setTabBarItemType(.setting)))
        ]
        #if os(visionOS)
        effects.append(.send(.setting(.selectMacScreen(.account))))
        #else
        effects.append(.send(.setting(.settingRowTapped(.account))))
        #endif
        if !cookieClient.didLogin {
            // A Setting sheet has to finish presenting before it can push Login.
            let delay = opensSettingAsSheet(state) ? 1200 : 200
            effects.append(
                .run { send in
                    try await Task.sleep(for: .milliseconds(delay))
                    await send(.setting(.pushLogin))
                }
            )
        }
        return .merge(effects)
    }
    #endif

    func pushDeepLinkGallery(
        _ gallery: Gallery,
        deepLink: GalleryDeepLink?,
        state: inout State
    ) -> Effect<Action> {
        let galleryState = GalleryReducer.State(gallery: gallery, pendingDeepLink: deepLink)
        let screen = GalleryPath.State.gallery(galleryState)
        let presentationEffect: Effect<Action>
        if state.presentationState.pushesGalleryDeepLinks && !state.presentationState.usesMacWindowRouting {
            presentationEffect = pushDeepLinkGalleryOntoActiveTab(screen, state: &state)
        } else {
            presentationEffect = switch state.tabBarState.macSidebarItem {
            case .home:
                GalleryNavigation.presentationEffect(
                    id: state.homeState.path.appendGuardingDuplicate(.gallery(screen)),
                    screen: screen,
                    embed: { .home(.path(.element(id: $0, action: .gallery($1)))) }
                )
            case .search:
                GalleryNavigation.presentationEffect(
                    id: state.searchRootState.path.appendGuardingDuplicate(.gallery(screen)),
                    screen: screen,
                    embed: { .searchRoot(.path(.element(id: $0, action: .gallery($1)))) }
                )
            case .frontPage:
                GalleryNavigation.presentationEffect(
                    id: state.macBrowseState.frontPagePath.appendGuardingDuplicate(screen),
                    screen: screen,
                    embed: { .macBrowse(.frontPagePath(.element(id: $0, action: $1))) }
                )
            case .popular:
                GalleryNavigation.presentationEffect(
                    id: state.macBrowseState.popularPath.appendGuardingDuplicate(screen),
                    screen: screen,
                    embed: { .macBrowse(.popularPath(.element(id: $0, action: $1))) }
                )
            case .watched:
                GalleryNavigation.presentationEffect(
                    id: state.macBrowseState.watchedPath.appendGuardingDuplicate(screen),
                    screen: screen,
                    embed: { .macBrowse(.watchedPath(.element(id: $0, action: $1))) }
                )
            case .toplists:
                GalleryNavigation.presentationEffect(
                    id: state.macBrowseState.toplistsPath.appendGuardingDuplicate(screen),
                    screen: screen,
                    embed: { .macBrowse(.toplistsPath(.element(id: $0, action: $1))) }
                )
            case .history:
                GalleryNavigation.presentationEffect(
                    id: state.macBrowseState.historyPath.appendGuardingDuplicate(screen),
                    screen: screen,
                    embed: { .macBrowse(.historyPath(.element(id: $0, action: $1))) }
                )
            case .favorites:
                GalleryNavigation.presentationEffect(
                    id: state.favoritesState.path.appendGuardingDuplicate(screen),
                    screen: screen,
                    embed: { .favorites(.path(.element(id: $0, action: $1))) }
                )
            case .downloads:
                GalleryNavigation.presentationEffect(
                    id: state.downloadsState.path.appendGuardingDuplicate(screen),
                    screen: screen,
                    embed: { .downloads(.path(.element(id: $0, action: $1))) }
                )
            }
        }
        return .merge(
            presentationEffect,
            .run(operation: { [analyticsClient] _ in
                analyticsClient.send(.galleryDetailOpened(
                    category: gallery.category,
                    tagNamespaces: TagNamespaceCounts(tags: gallery.tags)
                ))
            })
        )
    }

    private func pushDeepLinkGalleryOntoActiveTab(
        _ screen: GalleryPath.State,
        state: inout State
    ) -> Effect<Action> {
        switch state.tabBarState.tabBarItemType {
        case .home:
            return GalleryNavigation.presentationEffect(
                id: state.homeState.path.appendGuardingDuplicate(.gallery(screen)),
                screen: screen,
                embed: { .home(.path(.element(id: $0, action: .gallery($1)))) }
            )
        case .library:
            switch state.libraryState.selection {
            case .downloads:
                return GalleryNavigation.presentationEffect(
                    id: state.downloadsState.path.appendGuardingDuplicate(screen),
                    screen: screen,
                    embed: { .downloads(.path(.element(id: $0, action: $1))) }
                )
            case .favorites, .none:
                return GalleryNavigation.presentationEffect(
                    id: state.favoritesState.path.appendGuardingDuplicate(screen),
                    screen: screen,
                    embed: { .favorites(.path(.element(id: $0, action: $1))) }
                )
            }
        case .search:
            return GalleryNavigation.presentationEffect(
                id: state.searchRootState.path.appendGuardingDuplicate(.gallery(screen)),
                screen: screen,
                embed: { .searchRoot(.path(.element(id: $0, action: .gallery($1)))) }
            )
        case .setting:
            let pushedID: StackElementID?
            if case .gallery(let top) = state.settingState.path.last, top.routeKey == screen.routeKey {
                pushedID = nil
            } else {
                state.settingState.path.append(.gallery(screen))
                pushedID = state.settingState.path.ids.last
            }
            return GalleryNavigation.presentationEffect(
                id: pushedID,
                screen: screen,
                embed: { .setting(.path(.element(id: $0, action: .gallery($1)))) }
            )
        }
    }

    func macSidebarSelectionEffect(
        item: MacSidebarItem,
        previousItem: MacSidebarItem,
        state: inout State
    ) -> Effect<Action> {
        if item == previousItem {
            return macSidebarReselectionEffect(item: item, state: &state)
        }
        return .merge(
            macSidebarTabAnalyticsEffect(for: item),
            macSidebarPresentationEffect(for: item, state: &state)
        )
    }

    func macSidebarPresentationEffect(for item: MacSidebarItem, state: inout State) -> Effect<Action> {
        switch item {
        case .home:
            .send(.home(.onPresented))
        case .search:
            .send(.searchRoot(.onPresented))
        case .frontPage:
            .send(.macBrowse(.frontPage(.onPresented)))
        case .popular:
            .send(.macBrowse(.popular(.onPresented)))
        case .watched:
            .send(.macBrowse(.watched(.onPresented)))
        case .toplists:
            .send(.macBrowse(.toplists(.onPresented)))
        case .history:
            .send(.macBrowse(.history(.onPresented)))
        case .favorites:
            .merge(
                .send(.library(.select(.favorites(state.favoritesState.favoritesIndex)))),
                .send(.downloads(.fetchFolders))
            )
        case .downloads:
            .send(.library(.select(.downloads(state.downloadsState.folderFilter))))
        }
    }

    private func macSidebarReselectionEffect(item: MacSidebarItem, state: inout State) -> Effect<Action> {
        switch item {
        case .home:
            if !state.homeState.path.isEmpty {
                state.homeState.path.removeAll()
                return .none
            }
            return .send(.home(.fetchAllGalleries))
        case .search:
            if !state.searchRootState.path.isEmpty {
                state.searchRootState.path.removeAll()
                return .none
            }
            return .send(.searchRoot(.fetchHistoryGalleries))
        case .frontPage:
            if !state.macBrowseState.frontPagePath.isEmpty {
                state.macBrowseState.frontPagePath.removeAll()
                return .none
            }
            return .send(.macBrowse(.frontPage(.fetchGalleries)))
        case .popular:
            if !state.macBrowseState.popularPath.isEmpty {
                state.macBrowseState.popularPath.removeAll()
                return .none
            }
            return .send(.macBrowse(.popular(.fetchGalleries)))
        case .watched:
            if !state.macBrowseState.watchedPath.isEmpty {
                state.macBrowseState.watchedPath.removeAll()
                return .none
            }
            return .send(.macBrowse(.watched(.fetchGalleries())))
        case .toplists:
            if !state.macBrowseState.toplistsPath.isEmpty {
                state.macBrowseState.toplistsPath.removeAll()
                return .none
            }
            return .send(.macBrowse(.toplists(.fetchGalleries())))
        case .history:
            if !state.macBrowseState.historyPath.isEmpty {
                state.macBrowseState.historyPath.removeAll()
                return .none
            }
            return .send(.macBrowse(.history(.fetchGalleries)))
        case .favorites:
            if !state.favoritesState.path.isEmpty {
                state.favoritesState.path.removeAll()
                return .none
            }
            return cookieClient.didLogin ? .send(.favorites(.fetchGalleries())) : .none
        case .downloads:
            if !state.downloadsState.path.isEmpty {
                state.downloadsState.path.removeAll()
                return .none
            }
            return .send(.downloads(.fetchDownloads))
        }
    }

    private func macSidebarTabAnalyticsEffect(for item: MacSidebarItem) -> Effect<Action> {
        let tab: TabBarItemType = switch item {
        case .home, .frontPage, .popular, .watched, .toplists, .history:
            .home
        case .search:
            .search
        case .favorites, .downloads:
            .library
        }
        return .run(operation: { [analyticsClient] _ in
            analyticsClient.send(.tabOpened(AppTab(tab)))
        })
    }

    func favoritesSyncEffect(forMacBrowse action: MacBrowseReducer.Action, state: State) -> Effect<Action> {
        let sync: FavoritesReducer.Action? = switch action {
        case .frontPage(.favorites(.delegate(let delegate))),
             .popular(.favorites(.delegate(let delegate))),
             .watched(.favorites(.delegate(let delegate))),
             .toplists(.favorites(.delegate(let delegate))),
             .history(.favorites(.delegate(let delegate))):
            favoritesSyncAction(for: delegate)
        case .frontPagePath(.element(id: let id, action: let pathAction)):
            state.macBrowseState.frontPagePath[id: id].flatMap({
                favoritesSyncAction(forGalleryPath: pathAction, in: $0)
            })
        case .popularPath(.element(id: let id, action: let pathAction)):
            state.macBrowseState.popularPath[id: id].flatMap({
                favoritesSyncAction(forGalleryPath: pathAction, in: $0)
            })
        case .watchedPath(.element(id: let id, action: let pathAction)):
            state.macBrowseState.watchedPath[id: id].flatMap({
                favoritesSyncAction(forGalleryPath: pathAction, in: $0)
            })
        case .toplistsPath(.element(id: let id, action: let pathAction)):
            state.macBrowseState.toplistsPath[id: id].flatMap({
                favoritesSyncAction(forGalleryPath: pathAction, in: $0)
            })
        case .historyPath(.element(id: let id, action: let pathAction)):
            state.macBrowseState.historyPath[id: id].flatMap({
                favoritesSyncAction(forGalleryPath: pathAction, in: $0)
            })
        default:
            nil
        }
        return sync.map({ .send(.favorites($0)) }) ?? .none
    }
}

// MARK: Cross-surface favorites cache forwarding
extension AppReducer {
    func favoritesSyncEffect(forPresentation action: PresentationReducer.Action, state: State) -> Effect<Action> {
        guard case .gallery(.presented(let sheetAction)) = action,
              let sheetState = state.presentationState.gallery,
              let sync = favoritesSyncAction(forSheet: sheetAction, in: sheetState)
        else { return .none }
        return .send(.favorites(sync))
    }

    func favoritesSyncEffect(forHome action: HomeReducer.Action, state: State) -> Effect<Action> {
        switch action {
        case .path(.element(id: let id, action: let pathAction)):
            guard let sync = favoritesSyncAction(
                forHomePath: pathAction,
                in: state.homeState.path[id: id]
            ) else { return .none }
            return .send(.favorites(sync))
        case .sheet(.presented(let sheetAction)):
            guard let sheetState = state.homeState.sheet,
                  let sync = favoritesSyncAction(forHomeSheet: sheetAction, in: sheetState)
            else { return .none }
            return .send(.favorites(sync))
        default:
            return .none
        }
    }

    func favoritesSyncEffect(forSearchRoot action: SearchRootReducer.Action, state: State) -> Effect<Action> {
        guard case .path(.element(id: let id, action: let pathAction)) = action else { return .none }
        let sync: FavoritesReducer.Action? = switch pathAction {
        case .search(.favorites(.delegate(let delegate))):
            favoritesSyncAction(for: delegate)
        case .gallery(let galleryPathAction):
            if case .gallery(let galleryPathState) = state.searchRootState.path[id: id] {
                favoritesSyncAction(forGalleryPath: galleryPathAction, in: galleryPathState)
            } else {
                nil
            }
        default:
            nil
        }
        return sync.map({ .send(.favorites($0)) }) ?? .none
    }

    func favoritesSyncEffect(forDownloads action: DownloadsReducer.Action, state: State) -> Effect<Action> {
        let sync: FavoritesReducer.Action? = switch action {
        case .favorites(.delegate(let delegate)):
            favoritesSyncAction(for: delegate)
        case .path(.element(id: let id, action: let pathAction)):
            state.downloadsState.path[id: id].flatMap({
                favoritesSyncAction(forGalleryPath: pathAction, in: $0)
            })
        default:
            nil
        }
        return sync.map({ .send(.favorites($0)) }) ?? .none
    }

    func favoritesSyncEffect(forSetting action: SettingReducer.Action, state: State) -> Effect<Action> {
        guard case .path(.element(id: let id, action: .gallery(let pathAction))) = action,
              case .gallery(let pathState) = state.settingState.path[id: id],
              let sync = favoritesSyncAction(forGalleryPath: pathAction, in: pathState)
        else { return .none }
        return .send(.favorites(sync))
    }

    private func favoritesSyncAction(
        forHomePath action: HomePath.Action,
        in pathState: HomePath.State?
    ) -> FavoritesReducer.Action? {
        switch action {
        case .frontPage(.favorites(.delegate(let delegate))),
             .popular(.favorites(.delegate(let delegate))),
             .toplists(.favorites(.delegate(let delegate))),
             .watched(.favorites(.delegate(let delegate))),
             .history(.favorites(.delegate(let delegate))):
            favoritesSyncAction(for: delegate)
        case .gallery(let galleryPathAction):
            if case .gallery(let galleryPathState) = pathState {
                favoritesSyncAction(forGalleryPath: galleryPathAction, in: galleryPathState)
            } else {
                nil
            }
        default:
            nil
        }
    }

    private func favoritesSyncAction(
        forHomeSheet action: HomeSheetReducer.Action,
        in sheetState: HomeSheetReducer.State
    ) -> FavoritesReducer.Action? {
        switch action {
        case .root(.frontPage(.favorites(.delegate(let delegate)))),
             .root(.popular(.favorites(.delegate(let delegate)))),
             .root(.toplists(.favorites(.delegate(let delegate)))),
             .root(.watched(.favorites(.delegate(let delegate)))),
             .root(.history(.favorites(.delegate(let delegate)))):
            favoritesSyncAction(for: delegate)
        case .root(.gallery(let gallerySheetAction)):
            if case .gallery(let gallerySheetState) = sheetState.root {
                favoritesSyncAction(forSheet: gallerySheetAction, in: gallerySheetState)
            } else {
                nil
            }
        case .gallery(.presented(let gallerySheetAction)):
            sheetState.gallery.flatMap({ favoritesSyncAction(forSheet: gallerySheetAction, in: $0) })
        default:
            nil
        }
    }

    private func favoritesSyncAction(
        forSheet action: GallerySheetReducer.Action,
        in sheetState: GallerySheetReducer.State
    ) -> FavoritesReducer.Action? {
        switch action {
        case .gallery(let galleryAction):
            favoritesSyncAction(forGallery: galleryAction, gid: sheetState.gallery.gid)
        case .path(.element(id: let id, action: let pathAction)):
            sheetState.path[id: id].flatMap({ favoritesSyncAction(forGalleryPath: pathAction, in: $0) })
        default:
            nil
        }
    }

    private func favoritesSyncAction(
        forGalleryPath action: GalleryPath.Action,
        in pathState: GalleryPath.State
    ) -> FavoritesReducer.Action? {
        switch action {
        case .gallery(let galleryAction):
            guard case .gallery(let galleryState) = pathState else { return nil }
            return favoritesSyncAction(forGallery: galleryAction, gid: galleryState.gid)
        case .gallerySearch(.favorites(.delegate(let delegate))):
            return favoritesSyncAction(for: delegate)
        default:
            return nil
        }
    }

    private func favoritesSyncAction(
        forGallery action: GalleryReducer.Action,
        gid: String
    ) -> FavoritesReducer.Action? {
        switch action {
        case .unfavorGalleryDone(.success):
            .externalFavoritesRemoved([gid])
        case .changeFavoriteCategoryDone(.success, let favIndex):
            .externalFavoritesMoved([gid], slot: favIndex)
        case .favorGalleryDone(.success, let favIndex):
            .externalFavoriteAdded(slot: favIndex)
        default:
            nil
        }
    }

    private func favoritesSyncAction(
        for delegate: GalleryFavoritesReducer.Delegate
    ) -> FavoritesReducer.Action {
        switch delegate {
        case .didRemove(let gids):
            .externalFavoritesRemoved(gids)
        case .didMove(let gids, let slot):
            .externalFavoritesMoved(gids, slot: slot)
        case .didAdd(_, let slot):
            .externalFavoriteAdded(slot: slot)
        }
    }
}
