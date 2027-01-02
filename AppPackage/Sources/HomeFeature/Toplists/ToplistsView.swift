import AppComponents
import AppModels
import AppTools
public import ComposableArchitecture
import CookieClient
import GalleryFeature
import GalleryListComponents
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import Sharing
public import SwiftUI
import TagTranslationFeature

public struct ToplistsView: View {
    @AccessibilityFocusState private var focusedGalleryID: String?
    @SharedReader(.didLogin) private var didLogin: Bool
    @Bindable private var store: StoreOf<ToplistsReducer>

    public init(store: StoreOf<ToplistsReducer>) {
        self.store = store
    }

    #if !os(macOS)
    private var navigationTitle: String {
        String(localized: .toplistsTitle(String(localized: .toplists), String(localized: store.type.value)))
    }
    #endif

    public var body: some View {
        let heroScope = GalleryHeroScope.galleryList("toplists:\(store.type.rawValue)")
        GalleryList(
            displayMode: store.setting.galleryListPresentation[.toplists],
            heroScope: heroScope,
            galleries: store.displayedGalleries,
            pageNumber: store.pageNumber,
            loadingState: store.loadingState ?? .idle,
            footerLoadingState: store.footerLoadingState ?? .idle,
            isOpeningReader: store.reading.isOpening,
            fetchAction: { store.send(.fetchGalleries()) },
            fetchMoreAction: { store.send(.fetchMoreGalleries) },
            navigateAction: {
                store.send(.delegate(.pushHeroGallery(
                    $0, heroOrigin: GalleryHeroID(scope: heroScope, gid: $0.gid)
                )))
            },
            readAction: { store.send(.reading(.openHero($0, scope: heroScope))) },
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
        .searchable(text: $store.keyword, placement: .platformDrawer, prompt: .filter)
        .macFindFocusable()
        .appAlert($store.scope(\.$alert, action: \.alert), text: $store.jumpPageIndex)
        .toolbar(content: toolbar)
        #if os(macOS)
        .navigationTitle(.toplists)
        .navigationSubtitle(Text(store.type.value))
        #else
        .navigationTitle(navigationTitle)
        #endif
    }

    private func toolbar() -> some ToolbarContent {
        ToolbarItemGroup(placement: .platformTopBarTrailing) {
            #if !os(macOS)
            GalleryLayoutPicker(scope: .toplists)
            #endif
            Menu {
                Picker(selection: $store.type.sending(\.setToplistsType)) {
                    ForEach(ToplistsType.allCases) { type in
                        Text(type.value).tag(type)
                    }
                } label: {
                    Text(.timeRange)
                }
                .pickerStyle(.inline)
            } label: {
                Label(.timeRange, systemSymbol: .dialLow)
                    .symbolRenderingMode(.hierarchical)
            }
            #if os(macOS)
            .menuIndicator(.hidden)
            #endif
            .disabled(store.alert != nil)
            if store.setting.galleryHost == .ehentai {
                JumpPageButton(pageNumber: store.pageNumber ?? .init()) {
                    store.send(.presentJumpPageAlert)
                }
                .disabled(store.alert != nil)
            }
        }
    }
}

#Preview("Initial") {
    NavigationStack {
        ToplistsView(
            store: .init(
                initialState: {
                    var state = ToplistsReducer.State()
                    state.rawGalleries[state.type] = Gallery.previews(count: 10)
                    return state
                }(),
                reducer: ToplistsReducer.init
            )
        )
    }
}
