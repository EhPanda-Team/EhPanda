import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import DateSeekFeature
import FiltersFeature
import GalleryFeature
import GalleryListComponents
import QuickSearchFeature
import Sharing
import SwiftUI
import TagTranslationFeature

#if os(macOS)
import Resources
#endif

struct SearchView: View {
    @AccessibilityFocusState private var focusedGalleryID: String?
    @SharedReader(.didLogin) private var didLogin: Bool
    @Bindable private var store: StoreOf<SearchReducer>

    init(store: StoreOf<SearchReducer>) {
        self.store = store
    }

    var body: some View {
        GalleryList(
            displayMode: store.setting.galleryListPresentation[.search],
            galleries: store.visibleGalleries,
            pageNumber: store.pageNumber,
            loadingState: store.reading.isOpening ? .loading : store.loadingState,
            footerLoadingState: store.footerLoadingState,
            fetchAction: { store.send(.fetchGalleries()) },
            fetchMoreAction: { store.send(.fetchMoreGalleries) },
            navigateAction: { store.send(.delegate(.pushGallery($0))) },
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
            filteredEmptyState: store.filteredEmptyState,
            isSkipCapped: store.skip.isCapped,
            loadMoreAction: { store.send(.loadMoreTapped) },
            refilterValue: store.siteListFilter
        )
        .galleryReading(store.scope(\.reading, action: \.reading))
        .galleryFavorites(store.scope(\.favorites, action: \.favorites)) { gid in
            focusedGalleryID = gid
        }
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
            item: $store.scope(\.$destination, action: \.destination).newSavedSearch
        ) { store in
            NewSavedSearchView(store: store)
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
        .navigationTitle(store.lastKeyword)
        #if os(macOS)
        .navigationSubtitle(String(localized: .RLocalizable.search))
        #endif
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
            SaveSearchButton {
                store.send(.saveSearchButtonTapped)
            }
            .disabled(!store.canSaveSearch)
            .macSaveSearchPopover(
                store: $store.scope(\.$destination, action: \.destination).newSavedSearch,
                content: { $0.privacyMask() }
            )
        }
        #else
        ToolbarItem(placement: .platformTopBarTrailing) {
            GalleryLayoutPicker(scope: .search)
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
            SaveSearchButton {
                store.send(.saveSearchButtonTapped)
            }
            .disabled(!store.canSaveSearch)
        }
        #endif
    }
}

#Preview("Initial") {
    SearchView(
        store: .init(
            initialState: {
                var state = SearchReducer.State()
                state.galleries = Gallery.previews(count: 10)
                return state
            }(),
            reducer: SearchReducer.init
        )
    )
}
