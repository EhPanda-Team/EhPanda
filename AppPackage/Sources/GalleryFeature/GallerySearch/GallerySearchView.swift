import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import FiltersFeature
import GalleryListComponents
import QuickSearchFeature
import Sharing
import SwiftUI
import TagTranslationFeature

struct GallerySearchView: View {
    @AccessibilityFocusState private var focusedGalleryID: String?
    @SharedReader(.didLogin) private var didLogin: Bool
    @Bindable private var store: StoreOf<GallerySearchReducer>
    #if os(macOS)
    // DetailSearch-Mac keeps the toolbar search field empty at rest while the active query lives in the title.
    @State private var macSearchText = ""
    #endif

    init(store: StoreOf<GallerySearchReducer>) {
        self.store = store
    }

    private var displayMode: GalleryListDisplayMode {
        #if os(macOS) || os(visionOS)
        .grid
        #else
        store.setting.galleryListPresentation[.search]
        #endif
    }

    var body: some View {
        GalleryList(
            displayMode: displayMode,
            heroScope: .detailSearch,
            galleries: store.visibleGalleries,
            pageNumber: store.pageNumber,
            loadingState: store.loadingState,
            footerLoadingState: store.footerLoadingState,
            isOpeningReader: store.reading.isOpening,
            fetchAction: { store.send(.fetchGalleries()) },
            fetchMoreAction: { store.send(.fetchMoreGalleries) },
            navigateAction: {
                store.send(.delegate(.pushHeroGallery(
                    $0, heroOrigin: GalleryHeroID(scope: .detailSearch, gid: $0.gid)
                )))
            },
            readAction: { store.send(.reading(.openHero($0, scope: .detailSearch))) },
            translateAction: {
                store.tagTranslator.lookup(word: $0, returnOriginal: !store.setting.translateTags)
            },
            favoriteActions: .from(
                store.scope(\.favorites, action: \.favorites),
                isSignedIn: didLogin
            ),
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
        #endif
        #if os(macOS)
        .searchable(text: $macSearchText, placement: .platformDrawer)
        .macFindFocusable()
        .searchSuggestions {
            TagSuggestionView(
                keyword: $macSearchText, translations: store.tagTranslator.translations,
                showsImages: store.setting.showImagesInTags, isEnabled: store.setting.showTagsSearchSuggestion
            )
        }
        .onSubmit(of: .search) {
            let trimmed = macSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            store.send(.fetchGalleries(trimmed))
            macSearchText = ""
        }
        #else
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
        #endif
        .toolbar(content: toolbar)
        .navigationTitle(store.lastKeyword)
    }

    @ToolbarContentBuilder
    private func toolbar() -> some ToolbarContent {
        #if os(macOS)
        ToolbarItemGroup(placement: .primaryAction) {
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
        PlatformToolbarOverflowMenu {
            #if os(iOS)
            GalleryLayoutPicker(scope: .search)
            #endif
            FiltersButton {
                store.send(.filtersButtonTapped)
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
    GallerySearchView(
        store: .init(
            initialState: {
                var state = GallerySearchReducer.State()
                state.galleries = Gallery.previews(count: 10)
                return state
            }(),
            reducer: GallerySearchReducer.init
        )
    )
}
