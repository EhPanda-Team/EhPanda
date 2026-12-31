import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import DownloadsFeature
import FavoritesFeature
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI

struct LibraryView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.tabBarPlacement) private var tabBarPlacement
    @Bindable var store: StoreOf<LibraryReducer>
    var favoritesStore: StoreOf<FavoritesReducer>
    var downloadsStore: StoreOf<DownloadsReducer>

    /// Read here, not in the page, because a split view's column has a size class of its own.
    private var hidesTabBarWhileSelecting: Bool {
        LibraryReducer.State.hidesTabBarWhileSelecting(
            isCompactWidth: horizontalSizeClass == .compact, usesSidebar: store.usesSidebar
        )
    }

    var body: some View {
        Group {
            if store.usesSidebar {
                LibrarySidebarView(
                    store: store, favoritesStore: favoritesStore, downloadsStore: downloadsStore,
                    hidesTabBarWhileSelecting: hidesTabBarWhileSelecting
                )
            } else {
                LibraryDetailView(
                    selection: store.selection, favoritesStore: favoritesStore,
                    downloadsStore: downloadsStore, showsCategoryControls: true,
                    hidesTabBarWhileSelecting: hidesTabBarWhileSelecting,
                    libraryTitleMenu: LibraryTitleMenu(
                        selection: $store.selection.sending(\.select),
                        favoritesIndex: favoritesStore.favoritesIndex,
                        downloadFilter: downloadsStore.folderFilter
                    )
                )
            }
        }
        .platformScrollEdgeEffect(tabBarPlacement == .bottomBar ? .soft : .automatic, for: .bottom)
        .onVisibleViewportChange { store.send(.viewportChanged($0)) }
        .background {
            WindowDeviceObservation { store.send(.deviceChanged($0)) }
        }
    }

}

private struct LibrarySidebarView: View {
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    let store: StoreOf<LibraryReducer>
    let favoritesStore: StoreOf<FavoritesReducer>
    let downloadsStore: StoreOf<DownloadsReducer>
    let hidesTabBarWhileSelecting: Bool

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            LibraryCategoriesList(
                store: store, favoritesStore: favoritesStore, downloadsStore: downloadsStore
            )
        } detail: {
            LibraryDetailView(
                selection: store.selection, favoritesStore: favoritesStore,
                downloadsStore: downloadsStore, showsCategoryControls: false,
                hidesTabBarWhileSelecting: hidesTabBarWhileSelecting, libraryTitleMenu: nil
            )
            .platformScrollEdgeEffect(.soft, for: .top)
        }
        .navigationSplitViewStyle(.balanced)
        .ignoresSafeArea(.container, edges: .top)
    }
}

private struct LibraryDetailView: View {
    let selection: LibraryGroup?
    let favoritesStore: StoreOf<FavoritesReducer>
    let downloadsStore: StoreOf<DownloadsReducer>
    let showsCategoryControls: Bool
    let hidesTabBarWhileSelecting: Bool
    let libraryTitleMenu: LibraryTitleMenu?

    var body: some View {
        switch selection {
        case .favorites:
            FavoritesView(
                store: favoritesStore, showsCategoryControls: showsCategoryControls,
                hidesTabBarWhileSelecting: hidesTabBarWhileSelecting, libraryTitleMenu: libraryTitleMenu
            )
        case .downloads:
            DownloadsView(
                store: downloadsStore, showsFolderManagement: showsCategoryControls,
                hidesTabBarWhileSelecting: hidesTabBarWhileSelecting, libraryTitleMenu: libraryTitleMenu
            )
        case .none:
            ContentUnavailableView {
                Label(.RLocalizable.library, systemSymbol: .booksVertical)
            } description: {
                Text(.RLocalizable.librarySelectionPrompt)
            }
            .platformScrollEdgeEffect(.soft, for: .top)
        }
    }
}

private struct LibraryCategoriesList: View {
    @Bindable var store: StoreOf<LibraryReducer>
    let favoritesStore: StoreOf<FavoritesReducer>
    let downloadsStore: StoreOf<DownloadsReducer>
    @State private var listWidth: CGFloat = 0

    /// The split view's sidebar column is narrower than the Library viewport, and a collapsed split view's list fills
    /// it, so the width alone tells the two apart (never a size class). The column draws sidebar rows; the collapsed
    /// list draws card rows.
    private var rowFill: CellHoverFill {
        listWidth < store.viewport.width ? .sidebarSelection : .cardRow
    }

    var body: some View {
        List(selection: $store.selection.sending(\.select)) {
            Section(isExpanded: $store.isDownloadsExpanded) {
                ForEach(downloadsStore.folders, id: \.self) { folder in
                    NavigationLink(value: LibraryGroup.downloads(.folder(folder))) {
                        Label(folder, systemSymbol: .folder)
                    }
                    .accessibilityIdentifier(AccessibilityIdentifiers.libraryDownloads(folder: folder))
                    .cellRowHover(rowFill)
                }
            } header: {
                Text(.RLocalizable.downloads)
            }
            .sectionActions {
                Button {
                    store.send(.manageFolders)
                } label: {
                    Label(.RLocalizable.manageFolders, systemSymbol: .folderBadgeGearshape)
                }
                .cellRowHover(rowFill)
                .accessibilityIdentifier("library-manage-folders")

                if downloadsStore.folders.isEmpty {
                    Button {
                        store.send(.createDefaultFolder)
                    } label: {
                        Label(.RLocalizable.createDefaultFolder, systemSymbol: .folderBadgePlus)
                    }
                    .cellRowHover(rowFill)
                    .disabled(downloadsStore.isCreatingDefaultFolder)
                    .accessibilityIdentifier("library-create-default-folder")
                }
            }

            Section(isExpanded: $store.isFavoritesExpanded) {
                ForEach(-1..<10, id: \.self) { index in
                    NavigationLink(value: LibraryGroup.favorites(index)) {
                        Label(favoritesStore.user.getFavoriteCategory(index: index), systemSymbol: .heart)
                    }
                    .accessibilityIdentifier(AccessibilityIdentifiers.libraryFavorites(index: index))
                    .cellRowHover(rowFill)
                }
            } header: {
                Text(.RLocalizable.favorites)
            }
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.libraryCategories)
        .listStyle(.sidebar)
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { listWidth = $0 }
        .navigationTitle(.RLocalizable.library)
        .toolbarTitleDisplayMode(.platformInlineLarge)
        .platformScrollEdgeEffect(.soft, for: .top)
    }
}
