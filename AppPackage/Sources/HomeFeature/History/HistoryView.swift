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

public struct HistoryView: View {
    @AccessibilityFocusState private var focusedGalleryID: String?
    @SharedReader(.didLogin) private var didLogin: Bool
    @Bindable private var store: StoreOf<HistoryReducer>

    public init(store: StoreOf<HistoryReducer>) {
        self.store = store
    }

    public var body: some View {
        GalleryList(
            displayMode: store.setting.galleryListPresentation[.history],
            heroScope: .history,
            galleries: store.filteredGalleries,
            // History pages through the device's own list, so its cursor is the index of the next entry to fetch.
            pageNumber: PageNumber(nextCursor: store.hasMoreHistory ? String(store.fetchedCount) : nil),
            loadingState: store.loadingState,
            footerLoadingState: store.footerLoadingState,
            isOpeningReader: store.reading.isOpening,
            // A leading list section, rather than a pinned top banner, keeps the navigation title
            // intact: only the most-recent records survive the launch-time prune.
            notice: .historyLimitDescription(limit: GalleryHistoryEntry.historyCap),
            fetchAction: { store.send(.fetchGalleries) },
            fetchMoreAction: { store.send(.fetchMoreGalleries) },
            navigateAction: {
                store.send(.delegate(.pushHeroGallery(
                    $0, heroOrigin: GalleryHeroID(scope: .history, gid: $0.gid)
                )))
            },
            readAction: { store.send(.reading(.openHero($0, scope: .history))) },
            translateAction: {
                store.tagTranslator.lookup(word: $0, returnOriginal: !store.setting.translateTags)
            },
            favoriteActions: .from(
                store.scope(\.favorites, action: \.favorites),
                isSignedIn: didLogin
            ),
            downloadBadges: store.downloadBadges,
            galleryFocus: $focusedGalleryID
        )
        .galleryReading(store.scope(\.reading, action: \.reading))
        .galleryFavorites(store.scope(\.favorites, action: \.favorites)) { gid in
            focusedGalleryID = gid
        }
        .searchable(text: $store.keyword, placement: .platformDrawer, prompt: .filter)
        .macFindFocusable()
        .toolbar(content: toolbar)
        .navigationTitle(.history)
    }

    private func toolbar() -> some ToolbarContent {
        ToolbarItemGroup(placement: .platformTopBarTrailing) {
            #if !os(macOS)
            GalleryLayoutPicker(scope: .history)
            #endif
            Button {
                store.send(.clearHistoryButtonTapped)
            } label: {
                Label(.RLocalizable.clear, systemSymbol: .trash)
            }
            .disabled(store.loadingState == .loading || store.galleryHistory.isEmpty)
            .confirmationDialog(
                $store.scope(\.$confirmationDialog, action: \.confirmationDialog)
            )
        }
    }
}

#Preview("Initial") {
    NavigationStack {
        HistoryView(
            store: .init(
                initialState: {
                    var state = HistoryReducer.State()
                    state.galleries = Gallery.previews(count: 10)
                    return state
                }(),
                reducer: HistoryReducer.init
            )
        )
    }
}
