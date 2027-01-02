import AppComponents
import AppModels
import AppTools
public import ComposableArchitecture
import CookieClient
import DateSeekFeature
import FiltersFeature
import GalleryFeature
import GalleryListComponents
import Resources
import Sharing
public import SwiftUI
import TagTranslationFeature

public struct FrontPageView: View {
    @AccessibilityFocusState private var focusedGalleryID: String?
    @SharedReader(.didLogin) private var didLogin: Bool
    @Bindable private var store: StoreOf<FrontPageReducer>

    public init(store: StoreOf<FrontPageReducer>) {
        self.store = store
    }

    public var body: some View {
        GalleryList(
            displayMode: store.setting.galleryListPresentation[.frontPage],
            heroScope: .galleryList("frontPage"),
            galleries: store.displayedGalleries,
            pageNumber: store.pageNumber,
            loadingState: store.loadingState,
            footerLoadingState: store.footerLoadingState,
            isOpeningReader: store.reading.isOpening,
            fetchAction: { store.send(.fetchGalleries) },
            fetchMoreAction: { store.send(.fetchMoreGalleries) },
            navigateAction: {
                store.send(.delegate(.pushHeroGallery(
                    $0, heroOrigin: GalleryHeroID(scope: .galleryList("frontPage"), gid: $0.gid)
                )))
            },
            readAction: { store.send(.reading(.openHero($0, scope: .galleryList("frontPage")))) },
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
        .searchable(text: $store.keyword, placement: .platformDrawer, prompt: .filter)
        .macFindFocusable()
        .onChange(of: store.visibleGalleries.isEmpty) { oldEmpty, newEmpty in
            guard oldEmpty, !newEmpty, let firstGallery = store.displayedGalleries.first else { return }
            focusedGalleryID = firstGallery.id
        }
        .toolbar(content: toolbar)
        .navigationTitle(.frontPage)
    }

    private func toolbar() -> some ToolbarContent {
        ToolbarItemGroup(placement: .platformTopBarTrailing) {
            #if !os(macOS)
            GalleryLayoutPicker(scope: .frontPage)
            #endif
            DateSeekButton(navigation: store.dateSeekNavigation) { navigation in
                store.send(.dateSeekButtonTapped(navigation))
            }
            #if os(macOS)
            .macDateSeekPopover(
                store: $store.scope(\.$destination, action: \.destination).dateSeek,
                content: { $0.privacyMask() }
            )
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
        FrontPageView(
            store: .init(
                initialState: {
                    var state = FrontPageReducer.State()
                    state.galleries = Gallery.previews(count: 10)
                    return state
                }(),
                reducer: FrontPageReducer.init
            )
        )
    }
}
