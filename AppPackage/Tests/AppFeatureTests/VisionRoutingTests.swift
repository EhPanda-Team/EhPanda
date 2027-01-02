import AnalyticsClient
import AppComponents
@testable import AppFeature
import AppLaunchAutomationClient
import AppModels
import ClipboardClient
import ComposableArchitecture
import CookieClient
import DownloadClient
import DownloadsFeature
import FavoritesClient
import FavoritesFeature
import Foundation
import GalleryClient
import GalleryFeature
import HapticsClient
import HomeFeature
import LibraryClient
import LogsClient
import SearchFeature
import SettingFeature
import Sharing
import SwiftUI
import Testing
import TestingSupport
import UserDefaultsClient

@Suite(.isolatedAppStorage)
struct VisionRoutingTests {
    @MainActor
    @Test
    func presentationReducerKeepsModalsWhilePushingDeepLinks() async throws {
        let errorInfo = ErrorInfo(error: .parseFailed, context: [.action: "VisionTest"])
        let greeting = Greeting(gainedEXP: 10)
        let gallery = sampleGallery(id: "42")
        let url = try #require(URL(string: "https://e-hentai.org/g/42/token-42/"))

        let store = TestStore(
            initialState: PresentationReducer.State(
                usesMacWindowRouting: false,
                pushesGalleryDeepLinks: true
            ),
            reducer: PresentationReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.date = .constant(Date(timeIntervalSince1970: 0))
                $0.downloadClient = .noop
                $0.hapticsClient = .noop
            }
        )

        await store.send(.presentErrorInfo(errorInfo)) {
            $0.destination = .errorInfo(errorInfo)
        }
        await store.send(.presentNewDawn(greeting)) {
            $0.destination = .newDawn(greeting)
        }
        await store.send(.presentGalleryDetail(gallery: gallery, downloaded: nil))
        await store.receive { action in
            if case .delegate(.pushDeepLinkGallery(let received, let deepLink)) = action {
                return received == gallery && deepLink == nil
            }
            return false
        }
        #expect(store.state.gallery == nil)

        await store.send(.handleGalleryLink(url: url, gallery: gallery))
        await store.receive { action in
            if case .delegate(.pushDeepLinkGallery(let received, let deepLink)) = action {
                return received == gallery && deepLink == GalleryDeepLink(pageIndex: nil, commentID: nil)
            }
            return false
        }
        #expect(store.state.gallery == nil)
        await store.finish()
    }

    @MainActor
    @Test
    func appReducerRoutesDeepLinkGalleryOntoActiveTabStack() async throws {
        let gallery = sampleGallery(id: "101")
        let url = try #require(URL(string: "https://e-hentai.org/g/101/token-101/"))

        let homeStore = makeAppStore(tab: .home)
        await homeStore.send(.presentation(.handleGalleryLink(url: url, gallery: gallery)))
        await homeStore.skipReceivedActions(strict: false)
        await homeStore.skipInFlightEffects(strict: false)
        #expect(homeStore.state.homeState.path.count == 1)
        #expect(homeStore.state.homeState.path.last?.routeKey == "gallery/gallery:101")

        let favoritesStore = makeAppStore(tab: .library, librarySelection: .favorites(-1))
        await favoritesStore.send(.presentation(.handleGalleryLink(url: url, gallery: gallery)))
        await favoritesStore.skipReceivedActions(strict: false)
        await favoritesStore.skipInFlightEffects(strict: false)
        #expect(favoritesStore.state.favoritesState.path.count == 1)
        #expect(favoritesStore.state.favoritesState.path.last?.routeKey == "gallery:101")

        let downloadsStore = makeAppStore(tab: .library, librarySelection: .downloads(.all))
        await downloadsStore.send(.presentation(.handleGalleryLink(url: url, gallery: gallery)))
        await downloadsStore.skipReceivedActions(strict: false)
        await downloadsStore.skipInFlightEffects(strict: false)
        #expect(downloadsStore.state.downloadsState.path.count == 1)
        #expect(downloadsStore.state.downloadsState.path.last?.routeKey == "gallery:101")

        let unsetLibraryStore = makeAppStore(tab: .library, librarySelection: nil)
        await unsetLibraryStore.send(.presentation(.handleGalleryLink(url: url, gallery: gallery)))
        await unsetLibraryStore.skipReceivedActions(strict: false)
        await unsetLibraryStore.skipInFlightEffects(strict: false)
        #expect(unsetLibraryStore.state.favoritesState.path.count == 1)
        #expect(unsetLibraryStore.state.downloadsState.path.isEmpty)

        let searchStore = makeAppStore(tab: .search)
        await searchStore.send(.presentation(.handleGalleryLink(url: url, gallery: gallery)))
        await searchStore.skipReceivedActions(strict: false)
        await searchStore.skipInFlightEffects(strict: false)
        #expect(searchStore.state.searchRootState.path.count == 1)
        #expect(searchStore.state.searchRootState.path.last?.routeKey == "gallery/gallery:101")

        let settingStore = makeAppStore(tab: .setting)
        await settingStore.send(.presentation(.handleGalleryLink(url: url, gallery: gallery)))
        await settingStore.skipReceivedActions(strict: false)
        await settingStore.skipInFlightEffects(strict: false)
        #expect(settingStore.state.settingState.path.count == 1)
        if case .gallery(let galleryPath) = settingStore.state.settingState.path.last {
            #expect(galleryPath.routeKey == "gallery:101")
        } else {
            Issue.record("Expected pushed gallery on Setting path")
        }
    }

    #if os(visionOS)
    @Test
    func visionOSWindowNeverPresentsDetailsModallyAndKeepsLibrarySidebar() async {
        let regular = WindowSizeClasses(horizontal: .regular, vertical: .regular)
        #expect(!regular.presentsModally)

        let presentationState = PresentationReducer.State()
        #expect(!presentationState.usesMacWindowRouting)
        #expect(presentationState.pushesGalleryDeepLinks)

        var libraryState = LibraryReducer.State(selection: .downloads(.all))
        libraryState.device = .other
        #expect(libraryState.usesSidebar)
    }

    @MainActor
    @Test
    func visionOSSettingTabStaysInlineAndOpenLoginSelectsAccountWithoutPushing() async {
        let store = makeAppStore(tab: .home)

        await store.send(.tabBar(.setTabBarItemType(.setting)))
        await store.receive(\.tabBar.delegate.openSetting)
        await store.receive(\.tabBar.selectSettingInline) {
            $0.tabBarState.tabBarItemType = .setting
        }
        #expect(store.state.presentationState.destination == nil)

        await store.send(.tabBar(.setTabBarItemType(.library)))
        await store.send(.favorites(.onNotLoginViewButtonTapped))
        await store.skipReceivedActions(strict: false)
        await store.skipInFlightEffects(strict: false)

        #expect(store.state.tabBarState.tabBarItemType == .setting)
        #expect(store.state.settingState.selectedMacScreen == .account)
        #expect(store.state.settingState.path.isEmpty)
        #expect(store.state.settingState.standaloneLogin != nil)
    }

    @MainActor
    @Test
    func visionOSLibrarySidebarRemainsEnabledAfterDeviceChangedToOther() async {
        let store = TestStore(
            initialState: LibraryReducer.State(selection: .favorites(-1)),
            reducer: LibraryReducer.init
        )

        await store.send(.deviceChanged(.other)) {
            $0.device = .other
        }
        #expect(store.state.usesSidebar)
    }
    #endif
}

private extension VisionRoutingTests {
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
    func makeAppStore(
        tab: TabBarItemType,
        librarySelection: LibraryGroup? = .favorites(-1)
    ) -> TestStoreOf<AppReducer> {
        let inMemoryStorage = InMemoryStorage()

        let store = withDependencies {
            $0.defaultInMemoryStorage = inMemoryStorage
        } operation: {
            var initialState = AppReducer.State()
            initialState.tabBarState.tabBarItemType = tab
            initialState.libraryState.selection = librarySelection
            initialState.presentationState = PresentationReducer.State(
                usesMacWindowRouting: false,
                pushesGalleryDeepLinks: true
            )
            initialState.settingState = SettingReducer.State(
                usesMacWindowRouting: false,
                usesSplitViewSettings: true,
                presentsLoginAsSheet: true
            )
            initialState.settingState.hasLoadedInitialSetting = true
            initialState.$privacyMaskBlur.withLock({ $0 = 0 })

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
                    $0.libraryClient = .noop
                    $0.logsClient = .noop
                    $0.userDefaultsClient = .noop
                }
            )
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        return store
    }
}
