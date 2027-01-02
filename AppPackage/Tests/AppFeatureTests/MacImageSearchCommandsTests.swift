import AnalyticsClient
@testable import AppFeature
import AppLaunchAutomationClient
import AppModels
import ClipboardClient
import ComposableArchitecture
import CookieClient
import DownloadClient
import FavoritesClient
import Foundation
import GalleryClient
import HapticsClient
import HomeFeature
import LogsClient
import SearchFeature
import SettingFeature
import Sharing
import Synchronization
import Testing
import TestingSupport
import UserDefaultsClient

@Suite(.isolatedAppStorage)
struct MacImageSearchCommandsTests {
    private static let sampleHash = "0123456789abcdef0123456789abcdef01234567"

    @MainActor
    @Test
    func findIsDisabledOnImageSearchResultsAndEnabledOnKeywordResults() throws {
        let resultURL = try #require(URL(string: "https://e-hentai.org/?f_shash=\(Self.sampleHash)"))
        let imageSession = ImageSearchSession(
            source: ImageSearchSource(resultURL: resultURL, options: ImageSearchOptions())
        )

        let keywordStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .search
            state.searchRootState.path.append(.search(SearchReducer.State(keyword: "artbook")))
        }
        #expect(keywordStore.state.canFocusMainWindowFind)

        let imageStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .search
            state.searchRootState.path.append(.search(SearchReducer.State(imageSession: imageSession)))
        }
        #expect(!imageStore.state.canFocusMainWindowFind)
    }

    @MainActor
    @Test
    func imageSearchCommandSwitchesToSearchAndOpensEntryOnRootOrResults() async throws {
        let rootStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .home
        }
        #expect(rootStore.state.canOpenMacImageSearch)

        await rootStore.send(.macCommandImageSearch)
        await rootStore.finish()
        await rootStore.skipReceivedActions(strict: false)

        #expect(rootStore.state.tabBarState.macSidebarItem == .search)
        #expect(rootStore.state.tabBarState.tabBarItemType == .search)
        if case .imageSearch = rootStore.state.searchRootState.destination {
            // Expected presentation on SearchRootReducer.
        } else {
            Issue.record("Expected ImageSearchReducer presented on SearchRootReducer")
        }

        let resultURL = try #require(URL(string: "https://e-hentai.org/?f_shash=\(Self.sampleHash)"))
        let imageSession = ImageSearchSession(
            source: ImageSearchSource(resultURL: resultURL, options: ImageSearchOptions())
        )
        let resultsStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .search
            state.searchRootState.path.append(.search(SearchReducer.State(imageSession: imageSession)))
        }

        await resultsStore.send(.macCommandImageSearch)
        await resultsStore.finish()
        await resultsStore.skipReceivedActions(strict: false)

        if case .search(let resultsState)? = resultsStore.state.searchRootState.path.last,
           case .imageSearch = resultsState.destination {
            // Expected presentation on active SearchReducer.
        } else {
            Issue.record("Expected ImageSearchReducer presented on active SearchReducer")
        }
    }

    @MainActor
    @Test
    func reloadCommandRefetchesImageResultURLWithoutUploading() async throws {
        let resultURL = try #require(URL(string: "https://e-hentai.org/?f_shash=\(Self.sampleHash)"))
        let imageSession = ImageSearchSession(
            source: ImageSearchSource(resultURL: resultURL, options: ImageSearchOptions())
        )
        let fetchedURL = Mutex<URL?>(nil)

        let baseFetch = GalleryClient.noop.fetchImageSearchGalleries
        var galleryClient = GalleryClient.noop
        galleryClient.fetchImageSearchGalleries = { host, url throws(AppError) in
            fetchedURL.withLock {
                $0 = url
            }
            return try await baseFetch(host, url)
        }

        let store = makeAppStore(
            prepare: { state in
                state.tabBarState.macSidebarItem = .search
                state.searchRootState.path.append(.search(SearchReducer.State(imageSession: imageSession)))
            },
            configureDependencies: {
                $0.galleryClient = galleryClient
            }
        )

        #expect(store.state.canReloadMainWindow(isSignedIn: true))
        await store.send(.macCommandReloadMainWindow)
        await store.finish()
        await store.skipReceivedActions(strict: false)

        #expect(fetchedURL.withLock({ $0 }) == resultURL)
    }

    @MainActor
    private func makeAppStore(
        prepare: (inout AppReducer.State) -> Void = { _ in },
        configureDependencies: (inout DependencyValues) -> Void = { _ in }
    ) -> TestStoreOf<AppReducer> {
        let inMemoryStorage = InMemoryStorage()
        let store = withDependencies {
            $0.defaultInMemoryStorage = inMemoryStorage
        } operation: {
            var initialState = AppReducer.State()
            initialState.presentationState = PresentationReducer.State(usesMacWindowRouting: true)
            initialState.settingState.hasLoadedInitialSetting = true
            initialState.settingState.$setting.withLock { setting in
                setting.ageDeclarationVersion = AgeDeclaration.currentVersion
                setting.analyticsLevel = .minimal
            }
            prepare(&initialState)

            return TestStore(
                initialState: initialState,
                reducer: AppReducer.init,
                withDependencies: {
                    $0.analyticsClient = .noop
                    $0.appLaunchAutomationClient = .none
                    $0.clipboardClient = .noop
                    $0.cookieClient = .noop
                    $0.date = .constant(Date(timeIntervalSince1970: 0))
                    $0.defaultInMemoryStorage = inMemoryStorage
                    $0.downloadClient = .noop
                    $0.favoritesClient = .noop
                    $0.galleryClient = .noop
                    $0.hapticsClient = .noop
                    $0.homeClient = .noop
                    $0.logsClient = .noop
                    $0.userDefaultsClient = .noop
                    $0.uuid = .incrementing
                    configureDependencies(&$0)
                }
            )
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        return store
    }
}
