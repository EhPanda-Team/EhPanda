import AnalyticsClient
@testable import AppFeature
import AppLaunchAutomationClient
import AppModels
import AppTools
import ClipboardClient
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
import UserDefaultsClient

@Suite(.isolatedAppStorage)
struct GalleryHeroTransitionRoutingTests {
    @MainActor
    @Test
    func browsingTapsPropagateScopedHeroOriginOnCompactPush() async {
        let gallery = sampleGallery(id: "421001")
        let download = sampleDownload(for: gallery)

        let favoritesStore = makeAppStore(window: .compactWidth)
        let favoritesOrigin = GalleryHeroID(scope: .favorites, gid: gallery.gid)
        await favoritesStore.send(.favorites(.galleryHeroTapped(gallery, heroOrigin: favoritesOrigin)))
        await favoritesStore.skipReceivedActions(strict: false)
        await favoritesStore.skipInFlightEffects(strict: false)
        #expect(favoritesStore.state.favoritesState.path.last?.gallery?.heroOrigin == favoritesOrigin)

        let downloadsStore = makeAppStore(window: .compactWidth, downloads: [download])
        let downloadsOrigin = GalleryHeroID(scope: .downloads, gid: gallery.gid)
        await downloadsStore.send(.downloads(.galleryHeroTapped(download.gid, heroOrigin: downloadsOrigin)))
        await downloadsStore.skipReceivedActions(strict: false)
        await downloadsStore.skipInFlightEffects(strict: false)
        #expect(downloadsStore.state.downloadsState.path.last?.gallery?.heroOrigin == downloadsOrigin)

        let searchRootStore = makeAppStore(window: .compactWidth)
        let recentOrigin = GalleryHeroID(scope: .recentGallery, gid: gallery.gid)
        await searchRootStore.send(.searchRoot(.galleryHeroTapped(gallery, heroOrigin: recentOrigin)))
        await searchRootStore.skipReceivedActions(strict: false)
        await searchRootStore.skipInFlightEffects(strict: false)
        #expect(searchRootStore.state.searchRootState.path.last?.gallery?.gallery?.heroOrigin == recentOrigin)

        let searchResultsStore = makeAppStore(window: .compactWidth)
        let searchOrigin = GalleryHeroID(scope: .searchResults, gid: gallery.gid)
        await searchResultsStore.send(.searchRoot(.pushSearch))
        if let searchID = searchResultsStore.state.searchRootState.path.ids.last {
            await searchResultsStore.send(
                .searchRoot(.path(.element(
                    id: searchID,
                    action: .search(.delegate(.pushHeroGallery(gallery, heroOrigin: searchOrigin)))
                )))
            )
            await searchResultsStore.skipReceivedActions(strict: false)
            await searchResultsStore.skipInFlightEffects(strict: false)
            #expect(searchResultsStore.state.searchRootState.path.last?.gallery?.gallery?.heroOrigin == searchOrigin)
        } else {
            Issue.record("Expected pushed Search screen")
        }

        let carouselStore = makeAppStore(window: .compactWidth)
        let carouselOrigin = GalleryHeroID(scope: .homeCarousel(slot: 2), gid: gallery.gid)
        await carouselStore.send(.home(.galleryHeroTapped(gallery, heroOrigin: carouselOrigin, from: .left)))
        await carouselStore.skipReceivedActions(strict: false)
        await carouselStore.skipInFlightEffects(strict: false)
        #expect(carouselStore.state.homeState.path.last?.gallery?.gallery?.heroOrigin == carouselOrigin)

        let frontPageStore = makeAppStore(window: .compactWidth)
        let frontPageOrigin = GalleryHeroID(scope: .homeFrontPage, gid: gallery.gid)
        await frontPageStore.send(.home(.galleryHeroTapped(gallery, heroOrigin: frontPageOrigin, from: .left)))
        await frontPageStore.skipReceivedActions(strict: false)
        await frontPageStore.skipInFlightEffects(strict: false)
        #expect(frontPageStore.state.homeState.path.last?.gallery?.gallery?.heroOrigin == frontPageOrigin)

        let toplistsStore = makeAppStore(window: .compactWidth)
        let toplistsOrigin = GalleryHeroID(scope: .homeToplist(15), gid: gallery.gid)
        await toplistsStore.send(.home(.galleryHeroTapped(gallery, heroOrigin: toplistsOrigin, from: .right)))
        await toplistsStore.skipReceivedActions(strict: false)
        await toplistsStore.skipInFlightEffects(strict: false)
        #expect(toplistsStore.state.homeState.path.last?.gallery?.gallery?.heroOrigin == toplistsOrigin)
    }

    #if !os(macOS) && !os(visionOS)
    @MainActor
    @Test
    func browsingTapsPropagateScopedHeroOriginToModalGallerySheetInRegularWindow() async {
        let gallery = sampleGallery(id: "421002")
        let download = sampleDownload(for: gallery)

        let favoritesStore = makeAppStore(window: .regular)
        let favoritesOrigin = GalleryHeroID(scope: .favorites, gid: gallery.gid)
        await favoritesStore.send(.favorites(.galleryHeroTapped(gallery, heroOrigin: favoritesOrigin)))
        await favoritesStore.skipReceivedActions(strict: false)
        await favoritesStore.skipInFlightEffects(strict: false)
        #expect(favoritesStore.state.presentationState.gallery?.heroOrigin == favoritesOrigin)

        let downloadsStore = makeAppStore(window: .regular, downloads: [download])
        let downloadsOrigin = GalleryHeroID(scope: .downloads, gid: gallery.gid)
        await downloadsStore.send(.downloads(.galleryHeroTapped(download.gid, heroOrigin: downloadsOrigin)))
        await downloadsStore.skipReceivedActions(strict: false)
        await downloadsStore.skipInFlightEffects(strict: false)
        #expect(downloadsStore.state.presentationState.gallery?.heroOrigin == downloadsOrigin)

        let searchStore = makeAppStore(window: .regular)
        let recentOrigin = GalleryHeroID(scope: .recentGallery, gid: gallery.gid)
        await searchStore.send(.searchRoot(.galleryHeroTapped(gallery, heroOrigin: recentOrigin)))
        await searchStore.skipReceivedActions(strict: false)
        await searchStore.skipInFlightEffects(strict: false)
        #expect(searchStore.state.presentationState.gallery?.heroOrigin == recentOrigin)

        let carouselStore = makeAppStore(window: .regular)
        let carouselOrigin = GalleryHeroID(scope: .homeCarousel(slot: 1), gid: gallery.gid)
        await carouselStore.send(.home(.galleryHeroTapped(gallery, heroOrigin: carouselOrigin, from: .left)))
        await carouselStore.skipReceivedActions(strict: false)
        await carouselStore.skipInFlightEffects(strict: false)
        #expect(carouselStore.state.presentationState.gallery?.heroOrigin == carouselOrigin)

        let frontPageStore = makeAppStore(window: .regular)
        let frontPageOrigin = GalleryHeroID(scope: .homeFrontPage, gid: gallery.gid)
        await frontPageStore.send(.home(.galleryHeroTapped(gallery, heroOrigin: frontPageOrigin, from: .left)))
        await frontPageStore.skipReceivedActions(strict: false)
        await frontPageStore.skipInFlightEffects(strict: false)
        #expect(frontPageStore.state.presentationState.gallery?.heroOrigin == frontPageOrigin)

        let toplistsStore = makeAppStore(window: .regular)
        let toplistsOrigin = GalleryHeroID(scope: .homeToplist(13), gid: gallery.gid)
        await toplistsStore.send(.home(.galleryHeroTapped(gallery, heroOrigin: toplistsOrigin, from: .right)))
        await toplistsStore.skipReceivedActions(strict: false)
        await toplistsStore.skipInFlightEffects(strict: false)
        #expect(toplistsStore.state.presentationState.gallery?.heroOrigin == toplistsOrigin)
    }
    #endif

    @MainActor
    @Test
    func deepLinkAndClipboardOpensLeaveHeroOriginNil() async throws {
        let gallery = sampleGallery(id: "421003")
        let url = try #require(URL(string: "https://e-hentai.org/g/421003/token-421003/"))

        let pushStore = makeAppStore(window: .compactWidth, pushesGalleryDeepLinks: true)
        await pushStore.send(.presentation(.handleGalleryLink(url: url, gallery: gallery)))
        await pushStore.skipReceivedActions(strict: false)
        await pushStore.skipInFlightEffects(strict: false)
        #expect(pushStore.state.homeState.path.last?.gallery?.gallery?.heroOrigin == nil)

        let modalStore = makeAppStore(window: .regular, pushesGalleryDeepLinks: false)
        await modalStore.send(.presentation(.handleGalleryLink(url: url, gallery: gallery)))
        await modalStore.skipReceivedActions(strict: false)
        await modalStore.skipInFlightEffects(strict: false)
        #expect(modalStore.state.presentationState.gallery?.heroOrigin == nil)
    }

    @Test
    func appendGuardingDuplicateDeduplicatesSameGalleryEvenWhenHeroOriginDiffers() {
        let gallery = sampleGallery(id: "421004")
        var stack = StackState<GalleryPath.State>()

        let firstID = stack.appendGuardingDuplicate(
            .gallery(.init(gallery: gallery, heroOrigin: GalleryHeroID(scope: .favorites, gid: gallery.gid)))
        )
        let duplicateID = stack.appendGuardingDuplicate(
            .gallery(.init(gallery: gallery, heroOrigin: GalleryHeroID(scope: .homeFrontPage, gid: gallery.gid)))
        )

        #expect(firstID != nil)
        #expect(duplicateID == nil)
        #expect(stack.count == 1)
    }
}

private extension GalleryHeroTransitionRoutingTests {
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

    func sampleDownload(for gallery: Gallery) -> DownloadedGallery {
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
                pages: [1: "1.jpg"]
            ),
            folderURL: URL(filePath: "/tmp/\(gallery.gid)"),
            folderName: gallery.gid,
            localCoverURL: nil,
            localPageURLs: [:],
            modificationDate: Date(timeIntervalSince1970: 0),
            displayStatus: .completed
        )
    }

    @MainActor
    func makeAppStore(
        window: WindowSizeClasses,
        downloads: [DownloadedGallery] = [],
        pushesGalleryDeepLinks: Bool? = nil
    ) -> TestStoreOf<AppReducer> {
        let inMemoryStorage = InMemoryStorage()

        let store = withDependencies {
            $0.defaultInMemoryStorage = inMemoryStorage
        } operation: {
            var initialState = AppReducer.State()
            initialState.windowSizeClasses = window
            initialState.settingState.hasLoadedInitialSetting = true
            initialState.downloadsState.downloads = downloads
            if let pushesGalleryDeepLinks {
                initialState.presentationState = PresentationReducer.State(
                    usesMacWindowRouting: false,
                    pushesGalleryDeepLinks: pushesGalleryDeepLinks
                )
            }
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
                    $0.galleryClient = .noop
                    $0.hapticsClient = .noop
                    $0.homeClient = .noop
                    $0.logsClient = .noop
                    $0.userDefaultsClient = .noop
                }
            )
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        return store
    }
}
