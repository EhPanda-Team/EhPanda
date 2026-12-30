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
    @Bindable private var store: StoreOf<AppReducer>
    #if os(macOS)
    @State private var macColumnVisibility: NavigationSplitViewVisibility = .all
    @State private var isHoveringSidebarSettings = false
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
            GallerySheetView(store: galleryStore, resizesForSearch: true)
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
            macTabContent(for: tabBarStore.macSidebarItem)
                .macToastOverlay(store: store)
                .environment(\.isMacTabActive, true)
        }
        // Each sidebar tab hosts its own NavigationStack<StackState<...>>. Keying NavigationSplitView by the
        // active item prevents Apple's shared detail NavigationColumnState from trapping on boundPathChange when
        // switching away from a tab with a pushed detail stack.
        .id(tabBarStore.macSidebarItem)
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
    private func macTabContent(for item: MacSidebarItem) -> some View {
        switch item {
        case .home:
            HomeView(store: store.scope(\.homeState, action: \.home))
        case .search:
            SearchRootView(store: store.scope(\.searchRootState, action: \.searchRoot))
        case .frontPage:
            GalleryNavigationContainer(
                store: store.scope(\.macBrowseState, action: \.macBrowse),
                state: \.frontPagePath,
                action: \.frontPagePath
            ) {
                FrontPageView(
                    store: store.scope(\.macBrowseState.frontPage, action: \.macBrowse.frontPage)
                )
            }
        case .popular:
            GalleryNavigationContainer(
                store: store.scope(\.macBrowseState, action: \.macBrowse),
                state: \.popularPath,
                action: \.popularPath
            ) {
                PopularView(
                    store: store.scope(\.macBrowseState.popular, action: \.macBrowse.popular)
                )
            }
        case .watched:
            GalleryNavigationContainer(
                store: store.scope(\.macBrowseState, action: \.macBrowse),
                state: \.watchedPath,
                action: \.watchedPath
            ) {
                WatchedView(
                    store: store.scope(\.macBrowseState.watched, action: \.macBrowse.watched)
                )
            }
        case .toplists:
            GalleryNavigationContainer(
                store: store.scope(\.macBrowseState, action: \.macBrowse),
                state: \.toplistsPath,
                action: \.toplistsPath
            ) {
                ToplistsView(
                    store: store.scope(\.macBrowseState.toplists, action: \.macBrowse.toplists)
                )
            }
        case .history:
            GalleryNavigationContainer(
                store: store.scope(\.macBrowseState, action: \.macBrowse),
                state: \.historyPath,
                action: \.historyPath
            ) {
                HistoryView(
                    store: store.scope(\.macBrowseState.history, action: \.macBrowse.history)
                )
            }
        case .favorites:
            FavoritesView(store: store.scope(\.favoritesState, action: \.favorites))
        case .downloads:
            DownloadsView(
                store: store.scope(\.downloadsState, action: \.downloads),
                showsFolderManagement: true
            )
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
