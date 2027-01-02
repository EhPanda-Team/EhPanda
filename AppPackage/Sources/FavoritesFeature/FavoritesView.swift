public import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
public import ComposableArchitecture
import CookieClient
import DateSeekFeature
import GalleryFeature
import GalleryListComponents
import QuickSearchFeature
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI
import TagTranslationFeature

public struct FavoritesView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var focusedGalleryID: String?
    @AccessibilityFocusState private var isEmptyStateFocused: Bool
    /// The search field comes back open after select mode when the list is at its top (`selectionListTop`).
    @State private var returnsSearchExpanded = false
    @SharedReader(.didLogin) private var didLogin: Bool
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.tabBarPlacement) private var tabBarPlacement
    /// The layout switch of select mode writes the list's layout.
    @Shared(.setting) private var setting: Setting
    /// The width of the page, which decides the room the selection bar has for its title.
    @State private var pageWidth: CGFloat = 0
    #endif
    #if os(macOS)
    @State private var isDraggingMarquee = false
    #endif
    @Bindable private var store: StoreOf<FavoritesReducer>

    private let showsCategoryControls: Bool
    private let hidesTabBarWhileSelecting: Bool
    private let libraryTitleMenu: LibraryTitleMenu?
    private let embedsNavigationStack: Bool

    public init(
        store: StoreOf<FavoritesReducer>, showsCategoryControls: Bool = false,
        hidesTabBarWhileSelecting: Bool = false,
        libraryTitleMenu: LibraryTitleMenu? = nil, embedsNavigationStack: Bool = true
    ) {
        self.store = store
        self.showsCategoryControls = showsCategoryControls
        self.hidesTabBarWhileSelecting = hidesTabBarWhileSelecting
        self.libraryTitleMenu = libraryTitleMenu
        self.embedsNavigationStack = embedsNavigationStack
    }

    private var navigationTitle: String {
        let favoriteCategory = store.user.getFavoriteCategory(index: store.favoritesIndex)
        return (store.favoritesIndex == -1 ? String(localized: .RLocalizable.favorites) : favoriteCategory)
    }

    public var body: some View {
        if embedsNavigationStack {
            GalleryNavigationContainer(
                store: store,
                state: \.path,
                action: \.path
            ) {
                rootContent
            }
        } else {
            rootContent
        }
    }

    private var selectionTitle: LocalizedStringResource? {
        store.selection.isActive ? store.selection.title : nil
    }

    /// Which action on the selection is on its way, if one is. The page's other controls are off meanwhile.
    private var runningSelectionRequest: GalleryFavoritesReducer.SelectionRequestKind? {
        store.favorites.selectionRequest?.kind
    }

    /// The compact Library hides the field while selecting; the iPad sidebar layout keeps it (G-12).
    private var hidesSearchField: Bool {
        store.selection.isActive && showsCategoryControls
    }

    private var rootContent: some View {
        content
            .animation(.default, value: didLogin)
            .selectionMotion(store.selection)
            #if os(macOS)
            .selectionAnnouncements(store.selection, isPaused: isDraggingMarquee)
            #else
            .selectionAnnouncements(store.selection)
            #endif
            #if !os(macOS)
            .sheet(
                item: $store.scope(\.$destination, action: \.destination).quickSearch
            ) { store in
                QuickSearchView(store: store) { keyword in
                    self.store.send(.destination(.dismiss))
                    self.store.send(.fetchGalleries(keyword: keyword))
                }
                .privacyMask()
            }
            .sheet(
                item: $store.scope(\.$destination, action: \.destination).dateSeek
            ) { store in
                @Bindable var store = store
                DateSeekPickerView(
                    selectedDate: $store.date,
                    navigation: store.navigation,
                    seekAction: { store.send(.performSeek($0)) }
                )
                .privacyMask()
            }
            #endif
            .galleryReading(store.scope(\.reading, action: \.reading))
            .galleryFavorites(store.scope(\.favorites, action: \.favorites)) { gid in
                guard store.pendingVoiceOverFocus == nil else { return }
                if (store.galleries ?? []).contains(where: { $0.id == gid }) {
                    focusedGalleryID = gid
                }
            }
            .onChange(of: store.pendingVoiceOverFocus) { _, target in
                guard let target else { return }
                switch target {
                case .gallery(let id):
                    focusedGalleryID = id
                case .empty:
                    focusedGalleryID = nil
                    isEmptyStateFocused = true
                }
                store.send(.clearPendingVoiceOverFocus)
            }
            .selectionSearchable(
                text: $store.keyword, isSelecting: store.selection.isActive, isHidden: hidesSearchField,
                isExpanded: returnsSearchExpanded
            )
            .macFindFocusable()
            .searchSuggestions {
                TagSuggestionView(
                    keyword: $store.keyword, translations: store.tagTranslator.translations,
                    showsImages: store.setting.showImagesInTags, isEnabled: store.setting.showTagsSearchSuggestion
                )
            }
            .onSubmit(of: .search) {
                store.send(.fetchGalleries())
            }
            .toolbar(content: toolbar)
            .modifier(LibraryNavigationTitle(
                title: navigationTitle, menu: libraryTitleMenu, selectionTitle: selectionTitle
            ))
            // In a collapsed split view the way back to the categories would leave the selection open behind it.
            .platformNavigationBarBackButtonHidden(store.selection.isActive)
            // macOS has no tab bar and no select mode.
            #if os(iOS)
            .toolbar(store.selection.isActive && hidesTabBarWhileSelecting ? .hidden : .automatic, for: .tabBar)
            .onGeometryChange(for: CGFloat.self, of: \.size.width) { pageWidth = $0 }
            .safeAreaBar(edge: .bottom, spacing: 0) {
                if store.selection.isActive {
                    selectionActions
                }
            }
            #endif
    }

    @ContentBuilder private var content: some View {
        if didLogin {
            GalleryList(
                displayMode: store.setting.galleryListPresentation[.favorites],
                showsGridRating: false,
                heroScope: .favorites,
                galleries: store.galleries ?? [],
                pageNumber: store.pageNumber,
                loadingState: store.loadingState ?? .idle,
                footerLoadingState: store.footerLoadingState ?? .idle,
                isOpeningReader: store.reading.isOpening,
                fetchAction: { store.send(.fetchGalleries()) },
                fetchMoreAction: { store.send(.fetchMoreGalleries) },
                navigateAction: {
                    store.send(.galleryHeroTapped(
                        $0, heroOrigin: GalleryHeroID(scope: .favorites, gid: $0.gid)
                    ))
                },
                readAction: { store.send(.reading(.openHero($0, scope: .favorites))) },
                translateAction: {
                    store.tagTranslator.lookup(word: $0, returnOriginal: !store.setting.translateTags)
                },
                favoriteActions: .from(
                    store.scope(\.favorites, action: \.favorites),
                    isSignedIn: didLogin
                ),
                selection: GalleryListSelection(
                    isActive: store.selection.isActive,
                    selectedIDs: store.selection.selectedIDs,
                    toggle: { store.send(.toggleSelection(gid: $0)) },
                    start: { store.send(.selectGalleryTapped(gid: $0)) },
                    macClickStyle: .select,
                    selectMac: { store.send(.selectGallery(gid: $0, modifier: $1)) },
                    selectAllMac: { store.send(.selectAllVisible) },
                    updateMacMarquee: {
                        store.send(.updateMarqueeSelection(
                            intersectingGIDs: $0, baseSelection: $1, modifier: $2
                        ))
                    },
                    clearMac: { store.send(.endSelection) },
                    onMacMarqueeStateChange: {
                        #if os(macOS)
                        isDraggingMarquee = $0
                        #endif
                    }
                ),
                downloadBadges: store.downloadBadges,
                galleryFocus: $focusedGalleryID,
                scrollPositionID: $store.visibleGalleryID
            )
            .selectionListTop(isSearchHidden: hidesSearchField, returnsSearchExpanded: $returnsSearchExpanded)
            .disabled(store.selection.isActive && runningSelectionRequest != nil)
            #if os(iOS)
            // The action row's edge is the system's effect on the list. Outside select mode it stays as the Library
            // sets it.
            .platformScrollEdgeEffect(
                store.selection.isActive || tabBarPlacement == .bottomBar ? .soft : .automatic, for: .bottom
            )
            #endif
            .animation(reduceMotion ? nil : .default, value: (store.galleries ?? []).map(\.id))
            .accessibilityIdentifier(AccessibilityIdentifiers.favoritesGalleryList)
            .overlay {
                emptyView
                    .accessibilityFocused($isEmptyStateFocused)
                    .animation(.default) {
                        $0.visible(store.isEmpty)
                    }
            }
            .transition(.opacity)
        } else {
            NotLoginView(action: { store.send(.onNotLoginViewButtonTapped) })
                .transition(.opacity)
                .platformScrollEdgeEffect(.soft, for: .top)
        }
    }

    /// Nothing saved in the current category (owner decision). It has no button and lets touches through, so a
    /// pull on the list beneath still reloads it.
    private var emptyView: some View {
        ContentUnavailableView {
            Label(.favoritesEmptyTitle, systemSymbol: .heart)
        } description: {
            Text(.favoritesEmptyDescription)
        }
        .allowsHitTesting(false)
    }

    @ContentBuilder private func toolbar() -> some ToolbarContent {
        #if os(iOS)
        if store.selection.isActive {
            selectionToolbar()
        } else {
            browsingToolbar()
        }
        #else
        browsingToolbar()
        #endif
    }

    #if os(iOS)
    private func selectionToolbar() -> some ToolbarContent {
        let loadedIDs = (store.galleries ?? []).map(\.id)
        return SelectionBarContent(
            selectedCount: store.selection.selectedIDs.count,
            loadedCount: loadedIDs.count,
            pageWidth: pageWidth,
            areAllSelected: store.selection.containsAll(of: loadedIDs),
            layout: Binding($setting).galleryListPresentation[.favorites],
            isDisabled: runningSelectionRequest != nil,
            toggleSelectAll: { store.send(.toggleSelectAll) },
            confirm: { store.send(.endSelection) }
        )
    }

    /// The actions on the selected galleries. One runs at a time.
    private var selectionActions: some View {
        @Bindable var favorites = store.scope(\.favorites, action: \.favorites)
        let running = runningSelectionRequest
        let isDisabled = store.selection.selectedIDs.isEmpty || running != nil
        return SelectionToolbar {
            SelectionToolbarButton(
                .RLocalizable.myTagsMove, systemSymbol: .folder, isRunning: running == .move
            ) {
                store.send(.moveSelectionTapped)
            }
            .disabled(isDisabled)
            .accessibilityIdentifier(AccessibilityIdentifiers.gallerySelectionMove)
            SelectionToolbarButton(
                .RLocalizable.myTagsRemove, systemSymbol: .heartSlash, colorRole: .destructive,
                isRunning: running == .remove
            ) {
                store.send(.removeSelectionTapped)
            }
            .disabled(isDisabled)
            .accessibilityIdentifier(AccessibilityIdentifiers.gallerySelectionRemove)
            // On the control that asks, so the confirmation points at it.
            .confirmationDialog($favorites.scope(\.$removeConfirmation, action: \.removeConfirmation))
        }
        // The board stands the row 4 pt above the safe area on iPhone and 12 pt above it in a wide window.
        .padding(.bottom, horizontalSizeClass == .regular ? 12 : 4)
    }
    #endif

    /// The checkmark moves only once the server confirms the order (`selectSortOrder`).
    private func sortOrderPicker(_ orders: [FavoritesSortOrder]) -> some View {
        Picker(selection: $store.sortOrder.sending(\.selectSortOrder)) {
            ForEach(orders) { order in
                Text(order.value).tag(Optional(order))
            }
        } label: {
            Text(.sortOrder)
        }
        .pickerStyle(.inline)
    }

    @ContentBuilder private func browsingToolbar() -> some ToolbarContent {
        #if os(macOS)
        ToolbarItem(placement: .platformTopBarTrailing) {
            Menu {
                Picker(.RLocalizable.favorites, selection: $store.favoritesIndex.sending(\.setFavoritesIndex)) {
                    ForEach(-1..<10, id: \.self) { index in
                        Text(store.user.getFavoriteCategory(index: index)).tag(index)
                    }
                }
                .pickerStyle(.inline)
            } label: {
                Label(.RLocalizable.favorites, systemSymbol: .heart)
            }
            .menuIndicator(.hidden)
            .accessibilityIdentifier("library-favorites-category")
        }
        ToolbarItem(placement: .platformTopBarTrailing) {
            Menu {
                sortOrderPicker(FavoritesSortOrder.allCases)
            } label: {
                Label(.sortOrder, systemSymbol: .arrowUpArrowDown)
            }
            .menuIndicator(.hidden)
        }
        #else
        // The layout and the sort order share one menu, each in a section of its own.
        ToolbarItem(placement: .platformTopBarTrailing) {
            GalleryLayoutPicker(
                scope: .favorites, additionalTitle: .sortOrder, additionalValue: store.sortOrder?.value
            ) {
                sortOrderPicker([.favoritedTime, .lastUpdateTime])
            }
        }
        #endif
        #if os(macOS)
        ToolbarItem(placement: .platformTopBarTrailing) {
            DateSeekButton(navigation: store.dateSeekNavigation) { navigation in
                store.send(.dateSeekButtonTapped(navigation))
            }
            .macDateSeekPopover(
                store: $store.scope(\.$destination, action: \.destination).dateSeek,
                content: { $0.privacyMask() }
            )
        }
        ToolbarItem(placement: .platformTopBarTrailing) {
            QuickSearchButton {
                store.send(.quickSearchButtonTapped)
            }
            .macQuickSearchPopover(
                store: $store.scope(\.$destination, action: \.destination).quickSearch,
                searchAction: { keyword in
                    store.send(.destination(.dismiss))
                    store.send(.fetchGalleries(keyword: keyword))
                },
                content: { $0.privacyMask() }
            )
        }
        #else
        PlatformToolbarOverflowMenu {
            #if os(iOS)
            // First in the menu, in a section of its own (G-01).
            SelectGalleriesMenuSection(isDisabled: !didLogin || store.galleries?.isEmpty != false) {
                store.send(.selectTapped)
            }
            #endif
            if showsCategoryControls {
                Picker(.RLocalizable.favorites, selection: $store.favoritesIndex.sending(\.setFavoritesIndex)) {
                    ForEach(-1..<10, id: \.self) { index in
                        Text(store.user.getFavoriteCategory(index: index)).tag(index)
                    }
                }
                .accessibilityIdentifier("library-favorites-category")
            }
            // The menu's last section: the board divides Select, the categories and these two.
            Section {
                DateSeekButton(navigation: store.dateSeekNavigation) { navigation in
                    store.send(.dateSeekButtonTapped(navigation))
                }
                QuickSearchButton {
                    store.send(.quickSearchButtonTapped)
                }
            }
        }
        #endif
    }
}

#Preview("Initial") {
    withDependencies {
        $0.cookieClient = .previewLoggedIn
    } operation: {
        FavoritesView(
            store: .init(
                initialState: {
                    var state = FavoritesReducer.State()
                    state.rawGalleries[state.favoritesIndex] = Gallery.previews(count: 10)
                    return state
                }(),
                reducer: FavoritesReducer.init
            )
        )
    }
}
