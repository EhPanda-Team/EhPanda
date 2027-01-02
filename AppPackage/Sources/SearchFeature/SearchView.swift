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

    private var isImageSearch: Bool {
        store.source.is(\.image)
    }

    var body: some View {
        GalleryList(
            displayMode: store.setting.galleryListPresentation[.search],
            heroScope: .searchResults,
            galleries: store.visibleGalleries,
            pageNumber: store.pageNumber,
            loadingState: store.loadingState,
            footerLoadingState: store.footerLoadingState,
            isOpeningReader: store.reading.isOpening,
            showsHeader: isImageSearch,
            showsCustomEmpty: store.isImageSearchNoHits,
            fetchAction: { store.send(.fetchGalleries()) },
            fetchMoreAction: { store.send(.fetchMoreGalleries) },
            navigateAction: {
                store.send(.delegate(.pushHeroGallery(
                    $0, heroOrigin: GalleryHeroID(scope: .searchResults, gid: $0.gid)
                )))
            },
            readAction: { store.send(.reading(.openHero($0, scope: .searchResults))) },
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
            loginAction: { store.send(.openLoginTapped) },
            refilterValue: store.siteListFilter,
            header: {
                ImageSearchHeader(
                    previewData: store.imagePreviewData,
                    options: store.imageSearchSource?.options ?? ImageSearchOptions(),
                    editAction: { store.send(.imageSearchButtonTapped) }
                )
            },
            customEmpty: {
                ImageSearchNoHitsView(
                    editAction: { store.send(.imageSearchButtonTapped) },
                    choosePhotoAction: { store.send(.imageSearchButtonTapped) }
                )
            }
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
        .sheet(
            item: $store.scope(\.$destination, action: \.destination).imageSearch
        ) { store in
            ImageSearchView(store: store)
                .privacyMask()
        }
        .modifier(
            ConditionalKeywordSearchModifier(
                isEnabled: !isImageSearch,
                keyword: $store.keyword,
                translations: store.tagTranslator.translations,
                showsImages: store.setting.showImagesInTags,
                showsSuggestions: store.setting.showTagsSearchSuggestion,
                submitAction: { store.send(.fetchGalleries()) }
            )
        )
        .toolbar(content: toolbar)
        .toolbarTitleDisplayMode(isImageSearch ? .inline : .automatic)
        .navigationTitle(isImageSearch ? String(localized: .imageSearchResultsTitle) : store.lastKeyword)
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
            ImageSearchButton {
                store.send(.imageSearchButtonTapped)
            }
            if !isImageSearch {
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
            }
            FiltersButton {
                store.send(.filtersButtonTapped)
            }
            .macFiltersPopover(
                store: $store.scope(\.$destination, action: \.destination).filters,
                content: { $0.privacyMask() }
            )
            if !isImageSearch {
                SaveSearchButton {
                    store.send(.saveSearchButtonTapped)
                }
                .disabled(!store.canSaveSearch)
                .macSaveSearchPopover(
                    store: $store.scope(\.$destination, action: \.destination).newSavedSearch,
                    content: { $0.privacyMask() }
                )
            }
        }
        #else
        ToolbarItem(placement: .platformTopBarTrailing) {
            GalleryLayoutPicker(scope: .search)
        }
        if isImageSearch {
            ToolbarItem(placement: .platformTopBarTrailing) {
                ImageSearchButton {
                    store.send(.imageSearchButtonTapped)
                }
                .keyboardShortcut("i", modifiers: [.command, .shift])
            }
            ToolbarItem(placement: .platformTopBarTrailing) {
                FiltersButton {
                    store.send(.filtersButtonTapped)
                }
            }
            if store.dateSeekNavigation != nil {
                PlatformToolbarOverflowMenu {
                    DateSeekButton(navigation: store.dateSeekNavigation) { navigation in
                        store.send(.dateSeekButtonTapped(navigation))
                    }
                }
            }
        } else {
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
                ImageSearchButton {
                    store.send(.imageSearchButtonTapped)
                }
                .keyboardShortcut("i", modifiers: [.command, .shift])
                SaveSearchButton {
                    store.send(.saveSearchButtonTapped)
                }
                .disabled(!store.canSaveSearch)
            }
        }
        #endif
    }
}

private struct ConditionalKeywordSearchModifier: ViewModifier {
    let isEnabled: Bool
    @Binding var keyword: String
    let translations: [String: TagTranslation]
    let showsImages: Bool
    let showsSuggestions: Bool
    let submitAction: () -> Void

    func body(content: Content) -> some View {
        if isEnabled {
            content
                .searchable(text: $keyword, placement: .platformDrawer)
                .macFindFocusable()
                .searchSuggestions {
                    TagSuggestionView(
                        keyword: $keyword,
                        translations: translations,
                        showsImages: showsImages,
                        isEnabled: showsSuggestions
                    )
                }
                .onSubmit(of: .search) {
                    submitAction()
                }
        } else {
            content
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
