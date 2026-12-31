import AppModels
import AppTools
import ComposableArchitecture
import DownloadsFeature
import FavoritesFeature

/// A page that keeps the galleries chosen on it in its own state.
enum SelectionPage: Equatable, Sendable {
    case favorites
    case downloads
}

extension AppReducer.State {
    /// Which of those pages the app is showing: a tab and a Library source on iPhone and iPad, a sidebar destination
    /// on macOS. What only lies over the page, such as a sheet, the reader or a gallery pushed onto its list, leaves
    /// this as it is.
    var shownSelectionPage: SelectionPage? {
        #if os(macOS)
        switch tabBarState.macSidebarItem {
        case .favorites: .favorites
        case .downloads: .downloads
        case .home, .search, .frontPage, .popular, .watched, .toplists, .history: nil
        }
        #else
        guard tabBarState.tabBarItemType == .library else { return nil }
        return switch libraryState.selection {
        case .favorites: .favorites
        case .downloads: .downloads
        case nil: nil
        }
        #endif
    }
}

extension AppReducer {
    /// Ends the selection of the page that was left, so that no selection outlives it on screen (D-09). A page without
    /// one is sent nothing.
    func endSelectionEffect(leaving page: SelectionPage?, state: State) -> Effect<Action> {
        switch page {
        case .favorites where state.favoritesState.selection != GallerySelection():
            .send(.favorites(.endSelection))
        case .downloads where state.downloadsState.selection != GallerySelection():
            .send(.downloads(.endSelection))
        case .favorites, .downloads, nil:
            .none
        }
    }
}
