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

#if os(macOS)
import SFSafeSymbols
import SFSafeSymbolsExt
#endif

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
            galleries: store.displayedGalleries,
            pageNumber: store.pageNumber,
            loadingState: store.reading.isOpening ? .loading : store.loadingState,
            footerLoadingState: store.footerLoadingState,
            fetchAction: { store.send(.fetchGalleries) },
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
        .searchable(text: $store.keyword, placement: .platformDrawer, prompt: .filter)
        .onChange(of: store.visibleGalleries.isEmpty) { oldEmpty, newEmpty in
            guard oldEmpty, !newEmpty, let firstGallery = store.displayedGalleries.first else { return }
            focusedGalleryID = firstGallery.id
        }
        .toolbar(content: toolbar)
        .navigationTitle(.frontPage)
    }

    private func toolbar() -> some ToolbarContent {
        ToolbarItemGroup(placement: .platformTopBarTrailing) {
            #if os(macOS)
            Button {
                store.send(.fetchGalleries)
            } label: {
                Label(.reload, systemSymbol: .arrowClockwise)
            }
            .keyboardShortcut("r", modifiers: .command)
            .disabled(store.loadingState == .loading)
            #else
            GalleryLayoutPicker(scope: .frontPage)
            #endif
            DateSeekButton(navigation: store.dateSeekNavigation) { navigation in
                store.send(.dateSeekButtonTapped(navigation))
            }
            FiltersButton {
                store.send(.filtersButtonTapped)
            }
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
