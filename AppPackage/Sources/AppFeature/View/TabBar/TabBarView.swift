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

        TabView(selection: $tabBarStore.macSidebarItem.sending(\.setMacSidebarItem)) {
            Tab(value: MacSidebarItem.home) {
                HomeView(store: store.scope(\.homeState, action: \.home))
                    .macToastOverlay(store: store)
                    .environment(\.isMacTabActive, tabBarStore.macSidebarItem == .home)
            } label: {
                Label(.RLocalizable.home, systemSymbol: .house)
            }

            Tab(value: MacSidebarItem.search, role: .search) {
                SearchRootView(store: store.scope(\.searchRootState, action: \.searchRoot))
                    .macToastOverlay(store: store)
                    .environment(\.isMacTabActive, tabBarStore.macSidebarItem == .search)
            } label: {
                Label(.RLocalizable.search, systemSymbol: .magnifyingglass)
            }

            TabSection(.browse) {
                Tab(value: MacSidebarItem.frontPage) {
                    GalleryNavigationContainer(
                        store: store.scope(\.macBrowseState, action: \.macBrowse),
                        state: \.frontPagePath,
                        action: \.frontPagePath
                    ) {
                        FrontPageView(
                            store: store.scope(\.macBrowseState.frontPage, action: \.macBrowse.frontPage)
                        )
                    }
                    .macToastOverlay(store: store)
                    .environment(\.isMacTabActive, tabBarStore.macSidebarItem == .frontPage)
                } label: {
                    Label(.frontPage, systemSymbol: .newspaper)
                }

                Tab(value: MacSidebarItem.popular) {
                    GalleryNavigationContainer(
                        store: store.scope(\.macBrowseState, action: \.macBrowse),
                        state: \.popularPath,
                        action: \.popularPath
                    ) {
                        PopularView(
                            store: store.scope(\.macBrowseState.popular, action: \.macBrowse.popular)
                        )
                    }
                    .macToastOverlay(store: store)
                    .environment(\.isMacTabActive, tabBarStore.macSidebarItem == .popular)
                } label: {
                    Label(.popular, systemSymbol: .flame)
                }

                Tab(value: MacSidebarItem.watched) {
                    GalleryNavigationContainer(
                        store: store.scope(\.macBrowseState, action: \.macBrowse),
                        state: \.watchedPath,
                        action: \.watchedPath
                    ) {
                        WatchedView(
                            store: store.scope(\.macBrowseState.watched, action: \.macBrowse.watched)
                        )
                    }
                    .macToastOverlay(store: store)
                    .environment(\.isMacTabActive, tabBarStore.macSidebarItem == .watched)
                } label: {
                    Label(.watched, systemSymbol: .tag)
                }

                Tab(value: MacSidebarItem.toplists) {
                    GalleryNavigationContainer(
                        store: store.scope(\.macBrowseState, action: \.macBrowse),
                        state: \.toplistsPath,
                        action: \.toplistsPath
                    ) {
                        ToplistsView(
                            store: store.scope(\.macBrowseState.toplists, action: \.macBrowse.toplists)
                        )
                    }
                    .macToastOverlay(store: store)
                    .environment(\.isMacTabActive, tabBarStore.macSidebarItem == .toplists)
                } label: {
                    Label(.toplists, systemSymbol: .chartBar)
                }

                Tab(value: MacSidebarItem.history) {
                    GalleryNavigationContainer(
                        store: store.scope(\.macBrowseState, action: \.macBrowse),
                        state: \.historyPath,
                        action: \.historyPath
                    ) {
                        HistoryView(
                            store: store.scope(\.macBrowseState.history, action: \.macBrowse.history)
                        )
                    }
                    .macToastOverlay(store: store)
                    .environment(\.isMacTabActive, tabBarStore.macSidebarItem == .history)
                } label: {
                    Label(.history, systemSymbol: .clockArrowTriangleheadCounterclockwiseRotate90)
                }
            }

            TabSection(.RLocalizable.library) {
                Tab(value: MacSidebarItem.favorites) {
                    FavoritesView(store: store.scope(\.favoritesState, action: \.favorites))
                        .macToastOverlay(store: store)
                        .environment(\.isMacTabActive, tabBarStore.macSidebarItem == .favorites)
                } label: {
                    Label(.RLocalizable.favorites, systemSymbol: .heart)
                }

                Tab(value: MacSidebarItem.downloads) {
                    DownloadsView(
                        store: store.scope(\.downloadsState, action: \.downloads),
                        showsFolderManagement: true
                    )
                    .macToastOverlay(store: store)
                    .environment(\.isMacTabActive, tabBarStore.macSidebarItem == .downloads)
                } label: {
                    Label(.RLocalizable.downloads, systemSymbol: .arrowDownCircle)
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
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
