import AnalyticsClient
@testable import AppFeature
import AppLaunchAutomationClient
import AppModels
import AppTools
@testable import ClipboardClient
import ComposableArchitecture
import CookieClient
import DownloadClient
import DownloadsFeature
import FavoritesClient
import FavoritesFeature
import Foundation
import GalleryClient
import HapticsClient
import HomeFeature
import ImageLimitClient
import LogsClient
import NetworkingFeature
import Testing
import TestingSupport
@testable import UserDefaultsClient

/// Leaving Favorites or Downloads ends the selection made there (D-09). The page is a tab and a Library source on
/// iPhone and iPad, and a sidebar destination on macOS.
@Suite(.isolatedAppStorage)
struct SelectionClearingTests {
    enum Page: CaseIterable, Sendable {
        case favorites
        case downloads

        var other: Page {
            self == .favorites ? .downloads : .favorites
        }
    }

    /// What a page holds while galleries are chosen: select mode on iPhone and iPad, only the chosen ones on macOS.
    private static var chosen: GallerySelection {
        #if os(macOS)
        GallerySelection(selectedIDs: ["1"])
        #else
        GallerySelection(isActive: true, selectedIDs: ["1"])
        #endif
    }

    /// The gallery chosen on Downloads, which a reload of that page finds again.
    private static let download = DownloadedGallery(
        manifest: .init(
            gid: "1", host: .ehentai, token: "", title: "First", jpnTitle: nil,
            category: .doujinshi, language: .english, remoteCoverURL: nil,
            uploader: nil, tags: [], postedDate: Date(timeIntervalSince1970: 0), rating: 4, pages: [1: "1.jpg"]
        ),
        folderURL: URL(filePath: "/"), folderName: "Default", localCoverURL: nil,
        localPageURLs: [:], modificationDate: Date(timeIntervalSince1970: 0), displayStatus: .completed
    )

    private static func selection(of page: Page, in state: AppReducer.State) -> GallerySelection {
        page == .favorites ? state.favoritesState.selection : state.downloadsState.selection
    }

    /// The app showing `page`, with galleries chosen there.
    @MainActor
    private static func store(showing page: Page, isSelecting: Bool = true) -> TestStoreOf<AppReducer> {
        var state = AppReducer.State()
        state.tabBarState.tabBarItemType = .library
        state.tabBarState.macSidebarItem = page == .favorites ? .favorites : .downloads
        state.libraryState.selection = page == .favorites ? .favorites(-1) : .downloads(.all)
        state.downloadsState.downloads = [download]
        state.favoritesState.rawGalleries[-1] = [download.gallery]
        if isSelecting {
            switch page {
            case .favorites:
                state.favoritesState.selection = chosen
            case .downloads:
                state.downloadsState.selection = chosen
            }
        }
        return TestStore(initialState: state, reducer: AppReducer.init) {
            $0.analyticsClient = .noop
            $0.clipboardClient = .noop
            $0.cookieClient = .previewLoggedIn
            $0.date = .constant(Date(timeIntervalSince1970: 0))
            $0.downloadClient = .noop
            $0.downloadClient.fetchDownloads = { [download] }
            $0.favoritesClient = .noop
            $0.galleryClient = .noop
            $0.galleryClient.fetchFavoritesGalleries = { _, _, _, _ in
                .init(pageNumber: PageNumber(), galleries: [download.gallery])
            }
            $0.hapticsClient = .noop
            $0.homeClient = .noop
            $0.imageLimitClient = .noop
            $0.logsClient = .noop
            $0.userDefaultsClient = .noop
            $0.uuid = .incrementing
        }
    }

    /// Sends the action and takes in everything that follows from it.
    @MainActor
    private static func run(_ action: AppReducer.Action, in store: TestStoreOf<AppReducer>) async {
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.send(action)
        await store.finish()
        await store.skipReceivedActions(strict: false)
    }

    #if os(macOS)
    @MainActor
    @Test(arguments: Page.allCases)
    func anotherSidebarDestinationEndsTheSelection(page: Page) async {
        for item in [MacSidebarItem.home, page == .favorites ? .downloads : .favorites] {
            let store = Self.store(showing: page)
            await Self.run(.tabBar(.setMacSidebarItem(item)), in: store)
            #expect(Self.selection(of: page, in: store.state) == GallerySelection())

            // Shown again, the page has none.
            await Self.run(.tabBar(.setMacSidebarItem(page == .favorites ? .favorites : .downloads)), in: store)
            #expect(Self.selection(of: page, in: store.state) == GallerySelection())
        }
    }

    @MainActor
    @Test(arguments: Page.allCases)
    func theSameSidebarDestinationAgainKeepsTheSelection(page: Page) async {
        let store = Self.store(showing: page)
        await Self.run(.tabBar(.setMacSidebarItem(page == .favorites ? .favorites : .downloads)), in: store)
        #expect(Self.selection(of: page, in: store.state) == Self.chosen)
    }

    /// A link opens its gallery over the page's list, so the page is not left.
    @MainActor
    @Test(arguments: Page.allCases)
    func aLinkOverTheListKeepsTheSelection(page: Page) async {
        let store = Self.store(showing: page)
        await Self.run(.presentation(.delegate(.pushDeepLinkGallery(gallery: .preview, deepLink: nil))), in: store)
        #expect(Self.selection(of: page, in: store.state) == Self.chosen)
        #expect((page == .favorites ? store.state.favoritesState.path : store.state.downloadsState.path).count == 1)
    }
    #else
    @MainActor
    @Test(arguments: Page.allCases)
    func anotherTabEndsTheSelection(page: Page) async {
        for action in [AppReducer.Action.tabBar(.setTabBarItemType(.home)), .tabBar(.selectSettingInline)] {
            let store = Self.store(showing: page)
            await Self.run(action, in: store)
            #expect(Self.selection(of: page, in: store.state) == GallerySelection())

            // Shown again, the page has none.
            await Self.run(.tabBar(.setTabBarItemType(.library)), in: store)
            #expect(Self.selection(of: page, in: store.state) == GallerySelection())
        }
    }

    @MainActor
    @Test(arguments: Page.allCases)
    func anotherLibrarySourceEndsTheSelection(page: Page) async {
        let store = Self.store(showing: page)
        let other: LibraryGroup = page.other == .favorites ? .favorites(-1) : .downloads(.all)
        await Self.run(.library(.select(other)), in: store)
        #expect(Self.selection(of: page, in: store.state) == GallerySelection())

        let again: LibraryGroup = page == .favorites ? .favorites(-1) : .downloads(.all)
        await Self.run(.library(.select(again)), in: store)
        #expect(Self.selection(of: page, in: store.state) == GallerySelection())
    }

    @MainActor
    @Test(arguments: Page.allCases)
    func theSameTabAndSourceAgainKeepTheSelection(page: Page) async {
        let store = Self.store(showing: page)
        let same: LibraryGroup = page == .favorites ? .favorites(-1) : .downloads(.all)
        await Self.run(.library(.select(same)), in: store)
        await Self.run(.tabBar(.setTabBarItemType(.library)), in: store)
        #expect(Self.selection(of: page, in: store.state) == Self.chosen)
    }

    /// The iPad keeps its tabs while selecting, and a second tap on Library would otherwise load the first page again
    /// and drop what was chosen further down (G-14). The store is exhaustive: any load would fail the test.
    @MainActor
    @Test
    func theLibraryTabAgainLoadsNothingWhileFavoritesSelects() async {
        let store = Self.store(showing: .favorites)
        await store.send(.tabBar(.setTabBarItemType(.library)))
        await store.finish()
        #expect(store.state.favoritesState.selection == Self.chosen)
    }

    @MainActor
    @Test
    func theLibraryTabAgainStillReloadsFavoritesOutsideSelectMode() async {
        let store = Self.store(showing: .favorites, isSelecting: false)
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.send(.tabBar(.setTabBarItemType(.library)))
        await store.receive(\.favorites.fetchGalleries)
        await store.skipInFlightEffects(strict: false)
    }

    /// On iPhone a link shows its gallery in a sheet over the page, so the page is not left.
    @MainActor
    @Test(arguments: Page.allCases)
    func aLinksSheetKeepsTheSelection(page: Page) async throws {
        let store = Self.store(showing: page)
        let url = try #require(Gallery.preview.galleryURL ?? URL(string: "https://e-hentai.org/g/1/0123456789/"))
        await Self.run(.presentation(.handleGalleryLink(url: url, gallery: .preview)), in: store)
        #expect(store.state.presentationState.gallery != nil)
        #expect(Self.selection(of: page, in: store.state) == Self.chosen)
    }

    /// Log in, asked for from that sheet, goes to the Setting tab: the page is left.
    @MainActor
    @Test(arguments: Page.allCases)
    func goingFromALinkToAnotherPageEndsTheSelection(page: Page) async {
        let store = Self.store(showing: page)
        await Self.run(.presentation(.delegate(.openLogin)), in: store)
        #expect(store.state.tabBarState.tabBarItemType == .setting)
        #expect(Self.selection(of: page, in: store.state) == GallerySelection())
    }
    #endif
}
