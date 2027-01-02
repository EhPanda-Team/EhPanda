import AppComponents
import AppModels
import AppTools
public import ComposableArchitecture
import CookieClient
import FiltersFeature
import GalleryFeature
import GalleryListComponents
import Resources
import Sharing
public import SwiftUI
import TagTranslationFeature

public struct PopularView: View {
    @AccessibilityFocusState private var focusedGalleryID: String?
    @SharedReader(.didLogin) private var didLogin: Bool
    @Bindable private var store: StoreOf<PopularReducer>

    public init(store: StoreOf<PopularReducer>) {
        self.store = store
    }

    public var body: some View {
        GalleryList(
            displayMode: store.setting.galleryListPresentation[.popular],
            heroScope: .galleryList("popular"),
            galleries: store.displayedGalleries,
            pageNumber: nil,
            loadingState: store.loadingState,
            footerLoadingState: .idle,
            isOpeningReader: store.reading.isOpening,
            fetchAction: { store.send(.fetchGalleries) },
            navigateAction: {
                store.send(.delegate(.pushHeroGallery(
                    $0, heroOrigin: GalleryHeroID(scope: .galleryList("popular"), gid: $0.gid)
                )))
            },
            readAction: { store.send(.reading(.openHero($0, scope: .galleryList("popular")))) },
            translateAction: {
                store.tagTranslator.lookup(word: $0, returnOriginal: !store.setting.translateTags)
            },
            favoriteActions: .from(
                store.scope(\.favorites, action: \.favorites),
                isSignedIn: didLogin
            ),
            galleryFocus: $focusedGalleryID,
            filteredEmptyState: store.filteredEmptyState,
            refilterValue: store.siteListFilter
        )
        .galleryReading(store.scope(\.reading, action: \.reading))
        .galleryFavorites(store.scope(\.favorites, action: \.favorites)) { gid in
            focusedGalleryID = gid
        }
        #if !os(macOS)
        .sheet(
            item: $store.scope(\.$destination, action: \.destination).filters
        ) { store in
            FiltersView(store: store)
                .privacyMask()
        }
        #endif
        .searchable(text: $store.keyword, placement: .platformDrawer, prompt: .filter)
        .macFindFocusable()
        .toolbar(content: toolbar)
        .navigationTitle(.popular)
    }

    private func toolbar() -> some ToolbarContent {
        ToolbarItemGroup(placement: .platformTopBarTrailing) {
            #if !os(macOS)
            GalleryLayoutPicker(scope: .popular)
            #endif
            FiltersButton {
                store.send(.filtersButtonTapped)
            }
            #if os(macOS)
            .macFiltersPopover(
                store: $store.scope(\.$destination, action: \.destination).filters,
                content: { $0.privacyMask() }
            )
            #endif
        }
    }
}

#Preview("Initial") {
    NavigationStack {
        PopularView(
            store: .init(
                initialState: {
                    var state = PopularReducer.State()
                    state.galleries = Gallery.previews(count: 10)
                    return state
                }(),
                reducer: PopularReducer.init
            )
        )
    }
}
