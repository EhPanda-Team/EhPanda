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
import SFSafeSymbols
import SFSafeSymbolsExt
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
        .sheet(
            item: $store.scope(\.$destination, action: \.destination).quickSearch
        ) { store in
            QuickSearchView(store: store) { keyword in
                self.store.send(.destination(.dismiss))
                self.store.send(.fetchGalleries(keyword))
            }
            #if os(macOS)
            .frame(minWidth: 480, idealWidth: 520, minHeight: 420, idealHeight: 520)
            #endif
            .privacyMask()
        }
        .sheet(
            item: $store.scope(\.$destination, action: \.destination).newSavedSearch
        ) { store in
            NewSavedSearchView(store: store)
                #if os(macOS)
                .frame(minWidth: 440, idealWidth: 480, minHeight: 320, idealHeight: 380)
                #endif
                .privacyMask()
        }
        .sheet(
            item: $store.scope(\.$destination, action: \.destination).filters
        ) { store in
            FiltersView(store: store)
                #if os(macOS)
                .frame(width: 560, height: 700)
                #endif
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
            #if os(macOS)
            .frame(minWidth: 380, idealWidth: 420, minHeight: 440, idealHeight: 500)
            #endif
            .privacyMask()
        }
        .searchable(text: $store.keyword, placement: .platformDrawer)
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
        ToolbarItem(placement: .platformTopBarTrailing) {
            Button {
                store.send(.fetchGalleries())
            } label: {
                Label(.RLocalizable.reload, systemSymbol: .arrowClockwise)
            }
            .keyboardShortcut("r", modifiers: .command)
            .disabled(store.loadingState == .loading)
        }
        #else
        ToolbarItem(placement: .platformTopBarTrailing) {
            GalleryLayoutPicker(scope: .search)
        }
        #endif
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
