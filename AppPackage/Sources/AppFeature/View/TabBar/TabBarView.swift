import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import Dependencies
import DownloadsFeature
import FavoritesFeature
import GalleryFeature
import HomeFeature
import Resources
import SearchFeature
import SettingFeature
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI
import SystemNotification

struct TabBarView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Namespace private var galleryHeroNamespace
    @State private var heroMountedRegistry = HeroMountedSourceRegistry()
    @Bindable private var store: StoreOf<AppReducer>
    #if os(macOS)
    @State private var macColumnVisibility: NavigationSplitViewVisibility = .all
    @State private var isHoveringSidebarSettings = false
    @State private var macNavigationPath = [MacDetailDestinationID]()
    #endif

    init(store: StoreOf<AppReducer>) {
        self.store = store
    }

    var body: some View {
        Group {
            #if os(iOS)
            if #available(iOS 27.1, *) {
                tabs.toolbarVerticalCompressionBehavior(.prefersToolbarItems)
            } else {
                tabs
            }
            #elseif os(macOS)
            macTabs
            #else
            tabs
            #endif
        }
        .environment(\.galleryHeroNamespace, galleryHeroNamespace)
        .environment(\.heroMountedRegistry, heroMountedRegistry)
        .privacyMask()
        #if !os(macOS)
        .sheet(item: $store.presentationState.destination.newDawn) { greeting in
            NewDawnView(greeting: greeting.wrappedValue)
                .privacyMask()
        }
        .sheet(item: $store.presentationState.destination.errorInfo) { errorInfo in
            ErrorInfoView(errorInfo: errorInfo.wrappedValue)
                .privacyMask()
        }
        .sheet(item: $store.presentationState.destination.setting) { _ in
            SettingView(
                store: store.scope(\.settingState, action: \.setting)
            )
            .privacyMask()
        }
        .sheet(
            item: $store.scope(\.presentationState.$gallery, action: \.presentation.gallery),
            onDismiss: { store.send(.presentation(.galleryDismissalCompleted)) }
        ) { galleryStore in
            GallerySheetView(
                store: galleryStore,
                resizesForSearch: true,
                allowsHeroTransition: true
            )
            .environment(\.galleryHeroNamespace, galleryHeroNamespace)
            .environment(\.heroMountedRegistry, heroMountedRegistry)
            .privacyMask()
        }
        #endif
        .onChange(of: scenePhase) { _, newValue in
            store.send(.onScenePhaseChange(newValue))
        }
        .onChange(
            of: WindowSizeClasses(horizontal: horizontalSizeClass, vertical: verticalSizeClass),
            initial: true
        ) { _, newValue in
            store.send(.windowSizeClassesChanged(newValue))
        }
        .onOpenURL { store.send(.openURL($0)) }
    }

    #if os(macOS)
    @ViewBuilder private var macTabs: some View {
        @Bindable var tabBarStore = store.scope(\.tabBarState, action: \.tabBar)

        NavigationSplitView(columnVisibility: $macColumnVisibility) {
            List(selection: $tabBarStore.macSidebarItem.sending(\.setMacSidebarItem)) {
                Label(.RLocalizable.home, systemSymbol: .house)
                    .tag(MacSidebarItem.home)

                Label(.RLocalizable.search, systemSymbol: .magnifyingglass)
                    .tag(MacSidebarItem.search)

                Section(.browse) {
                    Label(.frontPage, systemSymbol: .newspaper)
                        .tag(MacSidebarItem.frontPage)
                    Label(.popular, systemSymbol: .flame)
                        .tag(MacSidebarItem.popular)
                    Label(.watched, systemSymbol: .tagCircle)
                        .tag(MacSidebarItem.watched)
                    Label(.toplists, systemSymbol: .listNumber)
                        .tag(MacSidebarItem.toplists)
                    Label(.history, systemSymbol: .clockArrowTriangleheadCounterclockwiseRotate90)
                        .tag(MacSidebarItem.history)
                }

                Section(.RLocalizable.library) {
                    Label(.RLocalizable.favorites, systemSymbol: .heart)
                        .tag(MacSidebarItem.favorites)
                    Label(.RLocalizable.downloads, systemSymbol: .arrowDownCircle)
                        .tag(MacSidebarItem.downloads)
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 180, ideal: 210, max: 260)
            .toolbar(removing: .sidebarToggle)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                macSidebarSettingsFooter
            }
        } detail: {
            let activeItem = tabBarStore.macSidebarItem
            let isHome = activeItem == .home
            let activePathIDs = macDetailDestinationIDs(for: activeItem)

            NavigationStack(path: $macNavigationPath) {
                ZStack {
                    HomeView(
                        store: store.scope(\.homeState, action: \.home),
                        embedsNavigationStack: false
                    )
                    .opacity(isHome ? 1 : 0)
                    .allowsHitTesting(isHome)
                    .accessibilityHidden(!isHome)
                    .environment(\.isMacTabActive, isHome)
                    .zIndex(isHome ? 1 : 0)

                    if !isHome {
                        macNonHomeTabContent(for: activeItem)
                            .environment(\.isMacTabActive, true)
                            .zIndex(2)
                    }
                }
                .macToastOverlay(store: store)
                .navigationDestination(for: MacDetailDestinationID.self) { destination in
                    macDetailDestination(for: destination)
                        .macToastOverlay(store: store)
                        .environment(\.isMacTabActive, true)
                }
            }
            .onChange(of: activePathIDs, initial: true) { _, newValue in
                if macNavigationPath != newValue {
                    macNavigationPath = newValue
                }
            }
            .onChange(of: macNavigationPath) { _, newValue in
                syncPoppedMacDetailPath(newValue, for: activeItem)
            }
        }
    }

    private var macSidebarSettingsFooter: some View {
        VStack(spacing: 0) {
            Divider()
            SettingsLink {
                Label(.RLocalizable.setting, systemSymbol: .gearshape)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background {
                        if isHoveringSidebarSettings {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.primary.opacity(0.06))
                        }
                    }
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .onHover { isHoveringSidebarSettings = $0 }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
    }

    @ViewBuilder
    private func macNonHomeTabContent(for item: MacSidebarItem) -> some View {
        switch item {
        case .home:
            EmptyView()
        case .search:
            SearchRootView(
                store: store.scope(\.searchRootState, action: \.searchRoot),
                embedsNavigationStack: false
            )
        case .frontPage:
            FrontPageView(
                store: store.scope(\.macBrowseState.frontPage, action: \.macBrowse.frontPage)
            )
        case .popular:
            PopularView(
                store: store.scope(\.macBrowseState.popular, action: \.macBrowse.popular)
            )
        case .watched:
            WatchedView(
                store: store.scope(\.macBrowseState.watched, action: \.macBrowse.watched)
            )
        case .toplists:
            ToplistsView(
                store: store.scope(\.macBrowseState.toplists, action: \.macBrowse.toplists)
            )
        case .history:
            HistoryView(
                store: store.scope(\.macBrowseState.history, action: \.macBrowse.history)
            )
        case .favorites:
            FavoritesView(
                store: store.scope(\.favoritesState, action: \.favorites),
                embedsNavigationStack: false
            )
        case .downloads:
            DownloadsView(
                store: store.scope(\.downloadsState, action: \.downloads),
                showsFolderManagement: true,
                embedsNavigationStack: false
            )
        }
    }

    private func macDetailDestinationIDs(for item: MacSidebarItem) -> [MacDetailDestinationID] {
        currentStackElementIDs(for: item).map {
            MacDetailDestinationID(tab: item, elementID: $0)
        }
    }

    private func syncPoppedMacDetailPath(_ newValue: [MacDetailDestinationID], for item: MacSidebarItem) {
        guard newValue.allSatisfy({ $0.tab == item }) else { return }
        let currentIDs = currentStackElementIDs(for: item)
        guard newValue.count < currentIDs.count else { return }
        popMacDetail(from: currentIDs[newValue.count], for: item)
    }

    private func currentStackElementIDs(for item: MacSidebarItem) -> [StackElementID] {
        switch item {
        case .home:
            Array(store.homeState.path.ids)
        case .search:
            Array(store.searchRootState.path.ids)
        case .frontPage:
            Array(store.macBrowseState.frontPagePath.ids)
        case .popular:
            Array(store.macBrowseState.popularPath.ids)
        case .watched:
            Array(store.macBrowseState.watchedPath.ids)
        case .toplists:
            Array(store.macBrowseState.toplistsPath.ids)
        case .history:
            Array(store.macBrowseState.historyPath.ids)
        case .favorites:
            Array(store.favoritesState.path.ids)
        case .downloads:
            Array(store.downloadsState.path.ids)
        }
    }

    private func popMacDetail(from id: StackElementID, for item: MacSidebarItem) {
        switch item {
        case .home:
            store.send(.home(.path(.popFrom(id: id))))
        case .search:
            store.send(.searchRoot(.path(.popFrom(id: id))))
        case .frontPage:
            store.send(.macBrowse(.frontPagePath(.popFrom(id: id))))
        case .popular:
            store.send(.macBrowse(.popularPath(.popFrom(id: id))))
        case .watched:
            store.send(.macBrowse(.watchedPath(.popFrom(id: id))))
        case .toplists:
            store.send(.macBrowse(.toplistsPath(.popFrom(id: id))))
        case .history:
            store.send(.macBrowse(.historyPath(.popFrom(id: id))))
        case .favorites:
            store.send(.favorites(.path(.popFrom(id: id))))
        case .downloads:
            store.send(.downloads(.path(.popFrom(id: id))))
        }
    }

    @ViewBuilder
    private func macDetailDestination(for destination: MacDetailDestinationID) -> some View {
        let id = destination.elementID
        switch destination.tab {
        case .home:
            if let childStore = store.scope(\.homeState.path[id: id], action: \.home.path[id: id]) {
                homeDestination(childStore)
            }
        case .search:
            if let childStore = store.scope(
                \.searchRootState.path[id: id], action: \.searchRoot.path[id: id]
            ) {
                searchRootDestination(childStore)
            }
        case .frontPage:
            if let childStore = store.scope(
                \.macBrowseState.frontPagePath[id: id], action: \.macBrowse.frontPagePath[id: id]
            ) {
                galleryDestination(childStore)
            }
        case .popular:
            if let childStore = store.scope(
                \.macBrowseState.popularPath[id: id], action: \.macBrowse.popularPath[id: id]
            ) {
                galleryDestination(childStore)
            }
        case .watched:
            if let childStore = store.scope(
                \.macBrowseState.watchedPath[id: id], action: \.macBrowse.watchedPath[id: id]
            ) {
                galleryDestination(childStore)
            }
        case .toplists:
            if let childStore = store.scope(
                \.macBrowseState.toplistsPath[id: id], action: \.macBrowse.toplistsPath[id: id]
            ) {
                galleryDestination(childStore)
            }
        case .history:
            if let childStore = store.scope(
                \.macBrowseState.historyPath[id: id], action: \.macBrowse.historyPath[id: id]
            ) {
                galleryDestination(childStore)
            }
        case .favorites:
            if let childStore = store.scope(\.favoritesState.path[id: id], action: \.favorites.path[id: id]) {
                galleryDestination(childStore)
            }
        case .downloads:
            if let childStore = store.scope(\.downloadsState.path[id: id], action: \.downloads.path[id: id]) {
                galleryDestination(childStore)
            }
        }
    }
    #endif

    @ViewBuilder private var tabs: some View {
        @Bindable var tabBarStore = store.scope(\.tabBarState, action: \.tabBar)

        TabView(selection: $tabBarStore.tabBarItemType.sending(\.setTabBarItemType)) {
            ForEach(TabBarItemType.allCases) { type in
                Tab(value: type) {
                    // The app-wide toast stands over each tab's own content, not over the TabView: a tab's safe area
                    // ends at its tab bar, so the toast clears the bar wherever it sits (bottom on iPhone, top on
                    // iPad) with no fixed or measured clearance (T-1). Only the selected tab is in the window, so
                    // the toast shows once.
                    Group {
                        switch type {
                        case .home:
                            HomeView(
                                store: store.scope(\.homeState, action: \.home)
                            )
                        case .library:
                            LibraryView(
                                store: store.scope(\.libraryState, action: \.library),
                                favoritesStore: store.scope(\.favoritesState, action: \.favorites),
                                downloadsStore: store.scope(\.downloadsState, action: \.downloads)
                            )
                        case .search:
                            SearchRootView(
                                store: store.scope(\.searchRootState, action: \.searchRoot)
                            )
                        case .setting:
                            SettingView(
                                store: store.scope(\.settingState, action: \.setting)
                            )
                        }
                    }
                    .toast(
                        $store.scope(\.presentationState.$toast, action: \.presentation.toast),
                        onErrorTap: { errorInfo in
                            store.send(.presentation(.presentErrorInfo(errorInfo)))
                        }
                    )
                } label: {
                    Label(type.title, systemSymbol: type.symbol)
                }
            }
        }
    }
}

#if os(macOS)
private struct MacDetailDestinationID: Hashable {
    let tab: MacSidebarItem
    let elementID: StackElementID
}

private extension View {
    func macToastOverlay(store: StoreOf<AppReducer>) -> some View {
        @Bindable var bindableStore = store
        return toast(
            $bindableStore.scope(\.presentationState.$toast, action: \.presentation.toast),
            onErrorTap: { errorInfo in
                store.send(.presentation(.presentErrorInfo(errorInfo)))
            }
        )
    }
}
#endif

// MARK: TabType
extension TabBarItemType {
    var title: LocalizedStringResource {
        switch self {
        case .home:
            return .RLocalizable.home
        case .library:
            return .RLocalizable.library
        case .search:
            return .RLocalizable.search
        case .setting:
            return .RLocalizable.setting
        }
    }
    var symbol: SFSymbol {
        switch self {
        case .home:
            return .houseCircle
        case .library:
            return .booksVerticalCircle
        case .search:
            return .magnifyingglassCircle
        case .setting:
            return .gearshapeCircle
        }
    }
}

#Preview("Initial") {
    TabBarView(store: .init(initialState: .init(), reducer: AppReducer.init))
}
