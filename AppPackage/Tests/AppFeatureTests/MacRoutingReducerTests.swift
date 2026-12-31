import AnalyticsClient
import AppComponents
@testable import AppFeature
import AppLaunchAutomationClient
import AppModels
import AppTools
@testable import ClipboardClient
import ComposableArchitecture
import CookieClient
import DownloadClient
import DownloadsFeature
import FavoritesFeature
import Foundation
import GalleryClient
import GalleryFeature
import HapticsClient
import HomeFeature
import LogsClient
import SearchFeature
import SettingFeature
import Sharing
import Testing
import TestingSupport
@testable import UserDefaultsClient

@Suite(.isolatedAppStorage)
struct MacRoutingReducerTests {
    @Test
    func windowSizeClassesPreserveModalPresentationOnIPadAndPushOnCompactOrMac() {
        #if os(macOS)
        #expect(!WindowSizeClasses.regular.presentsModally)
        #expect(!WindowSizeClasses.compactWidth.presentsModally)
        #expect(!WindowSizeClasses.compactHeight.presentsModally)
        #else
        #expect(WindowSizeClasses.regular.presentsModally)
        #expect(!WindowSizeClasses.compactWidth.presentsModally)
        #expect(!WindowSizeClasses.compactHeight.presentsModally)
        #endif
    }

    @MainActor
    @Test
    func presentationReducerEmitsPushDelegateAndUpdatesReadingProgressForPageDeepLink() async throws {
        let gallery = sampleGallery(id: "222")
        let url = try #require(URL(string: "ehpanda://e-hentai.org/s/abcdef0123/222-5"))
        let store = presentationStore()
        store.exhaustivity = .off(showSkippedAssertions: false)

        await store.send(.handleGalleryLink(url: url, gallery: gallery))
        await store.receive(\.updateReadingProgress)
        await store.receive { action in
            guard case let .delegate(.pushDeepLinkGallery(receivedGallery, deepLink)) = action else {
                return false
            }
            return receivedGallery == gallery && deepLink == .reading(page: 5)
        }
        await store.skipInFlightEffects(strict: false)

        #expect(store.state.gallery == nil)
        @Shared(.galleryHistory) var galleryHistory
        #expect(galleryHistory.first(where: { $0.gid == "222" })?.readingProgress == 5)
    }

    @MainActor
    @Test
    func presentationReducerPreservesCommentDeepLinkTargetWithoutSheet() async throws {
        let gallery = sampleGallery(id: "222")
        let url = try #require(URL(string: "https://e-hentai.org/g/222/abcdef0123/#c98"))
        let store = presentationStore()
        store.exhaustivity = .off(showSkippedAssertions: false)

        await store.send(.handleGalleryLink(url: url, gallery: gallery))
        await store.receive { action in
            guard case let .delegate(.pushDeepLinkGallery(receivedGallery, deepLink)) = action else {
                return false
            }
            return receivedGallery == gallery && deepLink == .comments(commentID: "98")
        }
        await store.skipInFlightEffects(strict: false)

        #expect(store.state.gallery == nil)
    }

    @MainActor
    @Test
    func presentationReducerRoutesClipboardLinkViaPushDelegate() async throws {
        let gallery = sampleGallery(id: "333")
        let url = try #require(URL(string: "https://e-hentai.org/g/333/abcdef0123/"))
        let store = TestStore(
            initialState: PresentationReducer.State(usesMacWindowRouting: true),
            reducer: PresentationReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.clipboardClient = .init(
                    url: { url },
                    changeCount: { 9 },
                    saveText: { _ in },
                    saveImage: { _, _ in },
                    saveImageData: { _ in false }
                )
                $0.date = .constant(Date(timeIntervalSince1970: 0))
                $0.downloadClient = .noop
                $0.hapticsClient = .noop
                $0.userDefaultsClient = .init(
                    getValue: { _ in 1 },
                    setValue: { _, _ in }
                )
            }
        )
        store.exhaustivity = .off(showSkippedAssertions: false)

        await store.send(.detectClipboardURL)
        await store.receive(\.handleDeepLink)
        await store.receive(\.fetchGallery)
        await store.send(.fetchGalleryDone(url: url, result: .success(gallery)))
        await store.receive(\.handleGalleryLink)
        await store.receive { action in
            guard case let .delegate(.pushDeepLinkGallery(receivedGallery, deepLink)) = action else {
                return false
            }
            return receivedGallery == gallery && deepLink == nil
        }
        await store.skipInFlightEffects(strict: false)

        #expect(store.state.gallery == nil)
    }

    @MainActor
    @Test(arguments: MacSidebarItem.allCases)
    func appReducerPushesDeepLinkGalleryOntoActiveColumnWithoutSheet(_ sidebarItem: MacSidebarItem) async {
        let gallery = sampleGallery(id: "444")
        let store = makeAppStore(sidebarItem: sidebarItem)
        let deepLink = GalleryDeepLink.comments(commentID: "42")

        await store.send(.presentation(.delegate(.pushDeepLinkGallery(gallery: gallery, deepLink: deepLink))))
        await store.skipReceivedActions(strict: false)
        await store.skipInFlightEffects(strict: false)

        #expect(store.state.presentationState.gallery == nil)
        #expect(activeStackCount(for: sidebarItem, state: store.state) == 1)
        #expect(activeTopPendingDeepLink(for: sidebarItem, state: store.state) == deepLink)
    }

    @MainActor
    @Test
    func appReducerPendingMacWindowRequestLifecycle() async {
        let store = makeAppStore(sidebarItem: .home)
        let errorInfo = ErrorInfo(error: .parseFailed, context: [.action: "test"])
        let greeting = Greeting.mock

        await store.send(.presentation(.presentErrorInfo(errorInfo)))
        await store.receive(\.presentation.delegate.openErrorInfoWindow, errorInfo) {
            $0.activeMacErrorInfo = errorInfo
            $0.pendingMacWindowRequest = .errorInfo(errorInfo)
        }
        #expect(store.state.presentationState.destination == nil)

        await store.send(.clearPendingMacWindowRequest) {
            $0.pendingMacWindowRequest = nil
        }
        #expect(store.state.activeMacErrorInfo == errorInfo)

        await store.send(.presentation(.presentNewDawn(greeting)))
        await store.receive(\.presentation.delegate.openNewDawnWindow, greeting) {
            $0.activeMacNewDawn = greeting
            $0.pendingMacWindowRequest = .newDawn(greeting)
        }
        #expect(store.state.presentationState.destination == nil)

        await store.send(.clearPendingMacWindowRequest) {
            $0.pendingMacWindowRequest = nil
        }
        #expect(store.state.activeMacNewDawn == greeting)
    }

    // The login window is macOS only; iPhone and iPad go to the Setting tab for it.
    #if os(macOS)
    @MainActor
    @Test
    func archivesLoginDelegateOpensMacLoginWindowAcrossStacks() async throws {
        let gallery = sampleGallery(id: "4217037")

        let browseStore = makeAppStore(sidebarItem: .frontPage)
        await browseStore.send(.macBrowse(.frontPage(.delegate(.pushGallery(gallery)))))
        let frontID = try #require(browseStore.state.macBrowseState.frontPagePath.ids.first)
        await browseStore.send(
            .macBrowse(.frontPagePath(.element(id: frontID, action: .gallery(.delegate(.openLogin)))))
        )
        await browseStore.receive(\.macBrowse.delegate.openLogin)
        #expect(browseStore.state.pendingMacWindowRequest == .login)
        await browseStore.skipInFlightEffects()

        let favoritesStore = makeAppStore(sidebarItem: .favorites)
        await favoritesStore.send(.favorites(.pushGalleryDetail(gallery)))
        let favID = try #require(favoritesStore.state.favoritesState.path.ids.first)
        await favoritesStore.send(
            .favorites(.path(.element(id: favID, action: .gallery(.delegate(.openLogin)))))
        )
        await favoritesStore.receive(\.favorites.delegate.openLogin)
        #expect(favoritesStore.state.pendingMacWindowRequest == .login)
        await favoritesStore.skipInFlightEffects()

        let searchStore = makeAppStore(sidebarItem: .search)
        await searchStore.send(.searchRoot(.pushGalleryDetail(gallery)))
        let searchID = try #require(searchStore.state.searchRootState.path.ids.first)
        await searchStore.send(
            .searchRoot(.path(.element(id: searchID, action: .gallery(.gallery(.delegate(.openLogin))))))
        )
        await searchStore.receive(\.searchRoot.delegate.openLogin)
        #expect(searchStore.state.pendingMacWindowRequest == .login)
        await searchStore.skipInFlightEffects()

        let homeStore = makeAppStore(sidebarItem: .home)
        await homeStore.send(.home(.pushGalleryDetail(gallery)))
        let homeID = try #require(homeStore.state.homeState.path.ids.first)
        await homeStore.send(
            .home(.path(.element(id: homeID, action: .gallery(.gallery(.delegate(.openLogin))))))
        )
        await homeStore.receive(\.home.delegate.openAccount)
        #expect(homeStore.state.pendingMacWindowRequest == .login)
        await homeStore.skipInFlightEffects()

        let downloadsStore = makeAppStore(sidebarItem: .downloads)
        await downloadsStore.send(.downloads(.pushGalleryDetail(makeDownload(for: gallery))))
        let downloadsID = try #require(downloadsStore.state.downloadsState.path.ids.first)
        await downloadsStore.send(
            .downloads(.path(.element(id: downloadsID, action: .gallery(.delegate(.openLogin)))))
        )
        await downloadsStore.receive(\.downloads.delegate.openLogin)
        #expect(downloadsStore.state.pendingMacWindowRequest == .login)
        await downloadsStore.skipInFlightEffects()
    }
    #endif
}

private extension MacRoutingReducerTests {
    func makeDownload(for gallery: Gallery) -> DownloadedGallery {
        DownloadedGallery(
            manifest: DownloadManifest(
                gid: gallery.gid,
                host: .ehentai,
                token: gallery.token,
                title: gallery.title,
                jpnTitle: nil,
                category: gallery.category,
                language: .english,
                remoteCoverURL: nil,
                uploader: gallery.uploader,
                tags: gallery.tags,
                postedDate: gallery.postedDate,
                rating: gallery.rating,
                pages: [1: "h1"]
            ),
            folderURL: URL(filePath: "/tmp/mac-routing-\(gallery.gid)"),
            folderName: gallery.gid,
            localCoverURL: nil,
            localPageURLs: [:],
            modificationDate: nil,
            displayStatus: .completed
        )
    }
    func sampleGallery(id: String) -> Gallery {
        Gallery(
            gid: id,
            token: "token-\(id)",
            title: "Gallery \(id)",
            rating: 4,
            tags: [],
            category: .doujinshi,
            uploader: "Uploader",
            pageCount: 10,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil
        )
    }

    @MainActor
    func presentationStore() -> TestStoreOf<PresentationReducer> {
        TestStore(
            initialState: PresentationReducer.State(usesMacWindowRouting: true),
            reducer: PresentationReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.date = .constant(Date(timeIntervalSince1970: 0))
                $0.downloadClient = .noop
                $0.hapticsClient = .noop
            }
        )
    }

    @MainActor
    func makeAppStore(sidebarItem: MacSidebarItem) -> TestStoreOf<AppReducer> {
        let inMemoryStorage = InMemoryStorage()

        let store = withDependencies {
            $0.defaultInMemoryStorage = inMemoryStorage
        } operation: {
            var initialState = AppReducer.State()
            initialState.tabBarState.macSidebarItem = sidebarItem
            initialState.presentationState = PresentationReducer.State(usesMacWindowRouting: true)
            initialState.settingState.hasLoadedInitialSetting = true

            return TestStore(
                initialState: initialState,
                reducer: AppReducer.init,
                withDependencies: {
                    $0.analyticsClient = .noop
                    $0.appLaunchAutomationClient = .none
                    $0.cookieClient = .noop
                    $0.date = .constant(Date(timeIntervalSince1970: 0))
                    $0.defaultInMemoryStorage = inMemoryStorage
                    $0.downloadClient = .noop
                    $0.galleryClient = .noop
                    $0.hapticsClient = .noop
                    $0.logsClient = .noop
                    $0.userDefaultsClient = .noop
                }
            )
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        return store
    }

    func activeStackCount(for item: MacSidebarItem, state: AppReducer.State) -> Int {
        switch item {
        case .home: state.homeState.path.count
        case .search: state.searchRootState.path.count
        case .frontPage: state.macBrowseState.frontPagePath.count
        case .popular: state.macBrowseState.popularPath.count
        case .watched: state.macBrowseState.watchedPath.count
        case .toplists: state.macBrowseState.toplistsPath.count
        case .history: state.macBrowseState.historyPath.count
        case .favorites: state.favoritesState.path.count
        case .downloads: state.downloadsState.path.count
        }
    }

    func activeTopPendingDeepLink(for item: MacSidebarItem, state: AppReducer.State) -> GalleryDeepLink? {
        switch item {
        case .home:
            guard case .gallery(.gallery(let detail)) = state.homeState.path.last else { return nil }
            return detail.pendingDeepLink
        case .search:
            guard case .gallery(.gallery(let detail)) = state.searchRootState.path.last else { return nil }
            return detail.pendingDeepLink
        case .frontPage:
            guard case .gallery(let detail) = state.macBrowseState.frontPagePath.last else { return nil }
            return detail.pendingDeepLink
        case .popular:
            guard case .gallery(let detail) = state.macBrowseState.popularPath.last else { return nil }
            return detail.pendingDeepLink
        case .watched:
            guard case .gallery(let detail) = state.macBrowseState.watchedPath.last else { return nil }
            return detail.pendingDeepLink
        case .toplists:
            guard case .gallery(let detail) = state.macBrowseState.toplistsPath.last else { return nil }
            return detail.pendingDeepLink
        case .history:
            guard case .gallery(let detail) = state.macBrowseState.historyPath.last else { return nil }
            return detail.pendingDeepLink
        case .favorites:
            guard case .gallery(let detail) = state.favoritesState.path.last else { return nil }
            return detail.pendingDeepLink
        case .downloads:
            guard case .gallery(let detail) = state.downloadsState.path.last else { return nil }
            return detail.pendingDeepLink
        }
    }
}
