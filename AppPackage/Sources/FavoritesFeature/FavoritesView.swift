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
    @SharedReader(.didLogin) private var didLogin: Bool
    @Bindable private var store: StoreOf<FavoritesReducer>

    private let showsCategoryControls: Bool
    private let libraryTitleMenu: LibraryTitleMenu?
    private let embedsNavigationStack: Bool

    public init(
        store: StoreOf<FavoritesReducer>, showsCategoryControls: Bool = false,
        libraryTitleMenu: LibraryTitleMenu? = nil, embedsNavigationStack: Bool = true
    ) {
        self.store = store
        self.showsCategoryControls = showsCategoryControls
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

    private var rootContent: some View {
        content
            .animation(.default, value: didLogin)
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
                }
                store.send(.clearPendingVoiceOverFocus)
            }
            .searchable(text: $store.keyword, placement: .platformDrawer)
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
            .modifier(LibraryNavigationTitle(title: navigationTitle, menu: libraryTitleMenu))
    }

    @ContentBuilder private var content: some View {
        if didLogin {
            GalleryList(
                displayMode: store.setting.galleryListPresentation[.favorites],
                showsGridRating: false,
                galleries: store.galleries ?? [],
                pageNumber: store.pageNumber,
                loadingState: store.reading.isOpening ? .loading : store.loadingState ?? .idle,
                footerLoadingState: store.footerLoadingState ?? .idle,
                fetchAction: { store.send(.fetchGalleries()) },
                fetchMoreAction: { store.send(.fetchMoreGalleries) },
                navigateAction: { store.send(.galleryTapped($0)) },
                readAction: { store.send(.reading(.open($0))) },
                translateAction: {
                    store.tagTranslator.lookup(word: $0, returnOriginal: !store.setting.translateTags)
                },
                favoriteActions: .from(
                    store.scope(\.favorites, action: \.favorites),
                    isSignedIn: didLogin
                ),
                downloadBadges: store.downloadBadges,
                galleryFocus: $focusedGalleryID,
                scrollPositionID: $store.visibleGalleryID
            )
            .animation(reduceMotion ? nil : .default, value: (store.galleries ?? []).map(\.id))
            .accessibilityIdentifier(AccessibilityIdentifiers.favoritesGalleryList)
            .overlay {
                emptyView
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
        #else
        ToolbarItem(placement: .platformTopBarTrailing) {
            GalleryLayoutPicker(scope: .favorites)
        }
        #endif
        ToolbarItem(placement: .platformTopBarTrailing) {
            Menu {
                Picker(selection: $store.sortOrder.sending(\.selectSortOrder)) {
                    ForEach(FavoritesSortOrder.allCases) { order in
                        Text(order.value).tag(Optional(order))
                    }
                } label: {
                    Text(.sortOrder)
                }
                .pickerStyle(.inline)
            } label: {
                Label(.sortOrder, systemSymbol: .arrowUpArrowDown)
            }
            #if os(macOS)
            .menuIndicator(.hidden)
            #endif
        }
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
            if showsCategoryControls {
                Picker(.RLocalizable.favorites, selection: $store.favoritesIndex.sending(\.setFavoritesIndex)) {
                    ForEach(-1..<10, id: \.self) { index in
                        Text(store.user.getFavoriteCategory(index: index)).tag(index)
                    }
                }
                .accessibilityIdentifier("library-favorites-category")
            }
            DateSeekButton(navigation: store.dateSeekNavigation) { navigation in
                store.send(.dateSeekButtonTapped(navigation))
            }
            QuickSearchButton {
                store.send(.quickSearchButtonTapped)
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
