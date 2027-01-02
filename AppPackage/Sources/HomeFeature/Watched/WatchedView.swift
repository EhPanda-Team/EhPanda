import AppComponents
import AppModels
import AppTools
public import ComposableArchitecture
import CookieClient
import DateSeekFeature
import FiltersFeature
import GalleryFeature
import GalleryListComponents
import QuickSearchFeature
import Resources
public import SwiftUI
import TagTranslationFeature

public struct WatchedView: View {
    @AccessibilityFocusState private var focusedGalleryID: String?
    @SharedReader(.didLogin) private var didLogin: Bool
    @Bindable private var store: StoreOf<WatchedReducer>

    public init(store: StoreOf<WatchedReducer>) {
        self.store = store
    }

    public var body: some View {
        content
        .animation(.default, value: didLogin)
        #if !os(macOS)
        .sheet(
            item: $store.scope(\.$destination, action: \.destination).quickSearch
        ) { store in
            QuickSearchView(store: store) { keyword in
                self.store.send(.destination(.dismiss))
                self.store.send(.fetchGalleries(keyword))
            }
            .privacyMask()
        }
        .sheet(
            item: $store.scope(\.$destination, action: \.destination).filters
        ) { store in
            FiltersView(store: store)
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
        .navigationTitle(.watched)
    }

    @ContentBuilder private var content: some View {
        if didLogin {
            GalleryList(
                displayMode: store.setting.galleryListPresentation[.watched],
                heroScope: .galleryList("watched"),
                galleries: store.visibleGalleries,
                pageNumber: store.pageNumber,
                loadingState: store.loadingState,
                footerLoadingState: store.footerLoadingState,
                isOpeningReader: store.reading.isOpening,
                fetchAction: { store.send(.fetchGalleries()) },
                fetchMoreAction: { store.send(.fetchMoreGalleries) },
                navigateAction: {
                    store.send(.delegate(.pushHeroGallery(
                        $0, heroOrigin: GalleryHeroID(scope: .galleryList("watched"), gid: $0.gid)
                    )))
                },
                readAction: { store.send(.reading(.openHero($0, scope: .galleryList("watched")))) },
                translateAction: {
                    store.tagTranslator.lookup(word: $0, returnOriginal: !store.setting.translateTags)
                },
                favoriteActions: .from(
                    store.scope(\.favorites, action: \.favorites),
                    isSignedIn: didLogin
                ),
                downloadBadges: store.downloadBadges,
                galleryFocus: $focusedGalleryID,
                filteredEmptyState: store.filteredEmptyState,
                isSkipCapped: store.skip.isCapped,
                loadMoreAction: { store.send(.loadMoreTapped) },
                refilterValue: store.siteListFilter
            )
            .galleryReading(store.scope(\.reading, action: \.reading))
            .galleryFavorites(store.scope(\.favorites, action: \.favorites)) { gid in
                focusedGalleryID = gid
            }
            .transition(.opacity)
        } else {
            NotLoginView(action: { store.send(.onNotLoginViewButtonTapped) })
                .transition(.opacity)
                .platformScrollEdgeEffect(.soft, for: .top)
        }
    }

    @ContentBuilder private func toolbar() -> some ToolbarContent {
        #if os(macOS)
        ToolbarItemGroup(placement: .platformTopBarTrailing) {
            DateSeekButton(navigation: store.dateSeekNavigation) { navigation in
                store.send(.dateSeekButtonTapped(navigation))
            }
            .macDateSeekPopover(
                store: $store.scope(\.$destination, action: \.destination).dateSeek,
                content: { $0.privacyMask() }
            )
            QuickSearchButton {
                store.send(.quickSearchButtonTapped)
            }
            .macQuickSearchPopover(
                store: $store.scope(\.$destination, action: \.destination).quickSearch,
                searchAction: { keyword in
                    store.send(.destination(.dismiss))
                    store.send(.fetchGalleries(keyword))
                },
                content: { $0.privacyMask() }
            )
            FiltersButton {
                store.send(.filtersButtonTapped)
            }
            .macFiltersPopover(
                store: $store.scope(\.$destination, action: \.destination).filters,
                content: { $0.privacyMask() }
            )
        }
        #else
        ToolbarItem(placement: .platformTopBarTrailing) {
            GalleryLayoutPicker(scope: .watched)
        }
        ToolbarItem(placement: .platformTopBarTrailing) {
            FiltersButton {
                store.send(.filtersButtonTapped)
            }
        }
        PlatformToolbarOverflowMenu {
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
        NavigationStack {
            WatchedView(
                store: .init(
                    initialState: {
                        var state = WatchedReducer.State()
                        state.galleries = Gallery.previews(count: 10)
                        return state
                    }(),
                    reducer: WatchedReducer.init
                )
            )
        }
    }
}
