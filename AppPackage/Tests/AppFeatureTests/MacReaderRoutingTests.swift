import AnalyticsClient
@testable import AppFeature
import AppLaunchAutomationClient
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import DownloadsFeature
import FavoritesFeature
import Foundation
import GalleryFeature
import HapticsClient
import HomeFeature
import LogsClient
@testable import ReadingFeature
import SearchFeature
import SettingFeature
import Sharing
import SwiftUI
import Testing
import TestingSupport
import UserDefaultsClient

@Suite(.isolatedAppStorage)
struct MacReaderRoutingTests {
    @MainActor
    @Test
    func galleryReducerOpenReadingRoutesToAppMacReaderSessionsWithoutLocalCover() async {
        let gallery = sampleGallery(id: "501")
        var galleryState = GalleryReducer.State(gallery: gallery, usesMacWindowRouting: true)
        galleryState.galleryDetail = .preview
        galleryState.previewConfig = .large(rows: 3)

        let store = makeAppStore { state in
            state.homeState.path.append(.gallery(.gallery(galleryState)))
        }
        guard let elementID = store.state.homeState.path.ids.first else {
            Issue.record("Expected gallery screen on home path")
            return
        }

        await store.send(
            .home(.path(.element(id: elementID, action: .gallery(.gallery(.openReadingDone(.failure(.notFound)))))))
        )
        await store.receive(\.macReaderSession)
        await store.skipInFlightEffects(strict: false)

        if case .gallery(.gallery(let detail)) = store.state.homeState.path[id: elementID] {
            #expect(detail.destination == nil)
        } else {
            Issue.record("Expected gallery state on home path")
        }
        let session = store.state.macReaderSessions[id: gallery.id]
        #expect(session != nil)
        #expect(session?.reader.previewConfig == .large(rows: 3))
        #expect(store.state.pendingMacWindowRequest == .reader(gid: gallery.id))

        await store.send(.home(.path(.element(id: elementID, action: .gallery(.gallery(.presentReading))))))
        await store.skipInFlightEffects(strict: false)
        #expect(store.state.macReaderSessions.count == 1)
    }

    @MainActor
    @Test
    func previewsReducerRoutesAndSyncsRequestedPageAcrossDeduplicatedOpen() async {
        let gallery = sampleGallery(id: "502")
        var galleryState = GalleryReducer.State(gallery: gallery, usesMacWindowRouting: true)
        galleryState.galleryDetail = .preview
        let previews = PreviewsReducer.State(gallery: gallery, usesMacWindowRouting: true)
        galleryState.inspector = .previews(previews)

        let store = makeAppStore { state in
            state.homeState.path.append(.gallery(.gallery(galleryState)))
        }
        guard let elementID = store.state.homeState.path.ids.first else {
            Issue.record("Expected gallery screen on home path")
            return
        }

        let openPreviews: GalleryPath.Action = .gallery(
            .inspector(.presented(.previews(.openReading(7))))
        )
        await store.send(.home(.path(.element(id: elementID, action: .gallery(openPreviews)))))
        await store.receive(\.macReaderSession)
        await store.skipInFlightEffects(strict: false)

        #expect(store.state.macReaderSessions[id: gallery.id] != nil)
        #expect(store.state.macReaderSessions[id: gallery.id]?.reader.explicitStartPage == nil)

        var secondOpen = ReadingReducer.State(gallery: gallery)
        secondOpen.explicitStartPage = 9
        await store.send(.openMacReader(secondOpen))
        await store.receive { action in
            guard case let .macReaderSession(.element(id: id, action: .reader(.turn(toPage: page)))) = action else {
                return false
            }
            return id == gallery.id && page == 9
        }
        await store.skipInFlightEffects(strict: false)

        #expect(store.state.macReaderSessions.count == 1)
        #expect(store.state.macReaderSessions[id: gallery.id]?.reader.position.displayedPage == 9)
    }

    @MainActor
    @Test
    func downloadsAndListOpenersRouteToAppMacReaderSessions() async {
        let downloadGallery = sampleGallery(id: "503")
        let listGallery = sampleGallery(id: "504")
        let firstDownload = makeDownload(for: downloadGallery)
        let secondDownload = makeDownload(for: listGallery)

        let store = makeAppStore(
            prepare: { state in
                state.downloadsState = DownloadsReducer.State(usesMacWindowRouting: true)
                state.downloadsState.downloads = [firstDownload]
                state.favoritesState.reading = GalleryReadingReducer.State(usesMacWindowRouting: true)
            },
            configureDependencies: {
                $0.downloadClient.loadManifest = { gid in
                    if gid == downloadGallery.gid {
                        return (firstDownload, firstDownload.manifest)
                    }
                    if gid == listGallery.gid {
                        return (secondDownload, secondDownload.manifest)
                    }
                    throw AppError.notFound
                }
            }
        )

        await store.send(.downloads(.openReading(downloadGallery.gid)))
        await store.receive(\.downloads.openReadingDone)
        await store.receive(\.macReaderSession)
        await store.skipInFlightEffects(strict: false)

        #expect(store.state.downloadsState.destination == nil)
        #expect(store.state.macReaderSessions[id: downloadGallery.gid] != nil)

        await store.send(.favorites(.reading(.open(listGallery))))
        await store.receive(\.favorites.reading.openDone)
        await store.receive(\.macReaderSession)
        await store.skipInFlightEffects(strict: false)

        #expect(store.state.favoritesState.reading.reader == nil)
        #expect(store.state.macReaderSessions[id: listGallery.gid] != nil)
    }

    @MainActor
    @Test
    func reopeningExistingSessionPreservesPositionAndFocusesWindow() async {
        let gallery = sampleGallery(id: "505")
        var existing = ReadingReducer.State(gallery: gallery)
        existing.readingProgress = 5

        let store = makeAppStore { state in
            state.macReaderHostMode = .standaloneWindow
            state.macReaderSessions.append(MacReaderSession(reader: existing))
        }
        await store.send(.macReaderSession(.element(id: gallery.id, action: .reader(.turn(toPage: 5)))))

        let reopen = ReadingReducer.State(gallery: gallery)
        await store.send(.openMacReader(reopen))
        await store.finish()

        #expect(store.state.macReaderSessions.count == 1)
        #expect(store.state.macReaderSessions[id: gallery.id]?.reader.position.page == 5)
        #expect(store.state.pendingMacWindowRequest == .reader(gid: gallery.id))
    }

    @MainActor
    @Test
    func closingMacReaderFlushesProgressRemovesSessionAndRefreshesDetailRing() async {
        let gallery = sampleGallery(id: "506")
        var existing = ReadingReducer.State(gallery: gallery)
        existing.readingProgress = 8

        let store = makeAppStore { state in
            state.macReaderHostMode = .inWindow
            state.activeInWindowReaderID = gallery.id
            state.macReaderSessions.append(MacReaderSession(reader: existing))
            state.homeState.path.append(.gallery(.gallery(GalleryReducer.State(gallery: gallery))))
        }
        guard let elementID = store.state.homeState.path.ids.first else {
            Issue.record("Expected gallery detail on home path")
            return
        }

        await store.send(.closeMacReader(id: gallery.id))
        await store.receive(\.macReaderSession)
        await store.receive(\.home)
        await store.finish()

        #expect(store.state.activeInWindowReaderID == nil)
        #expect(store.state.macReaderSessions[id: gallery.id] == nil)

        @Shared(.galleryHistory) var galleryHistory
        #expect(galleryHistory.readingProgress(gid: gallery.id) == 8)

        if case .gallery(.gallery(let detail)) = store.state.homeState.path[id: elementID] {
            #expect(detail.readingProgress == 8)
        } else {
            Issue.record("Expected refreshed gallery detail on home path")
        }
    }

    @MainActor
    @Test
    func backgroundScenePhaseFlushesAllActiveMacReaderSessions() async {
        let first = sampleGallery(id: "507")
        let second = sampleGallery(id: "508")
        var firstReader = ReadingReducer.State(gallery: first)
        firstReader.readingProgress = 4
        var secondReader = ReadingReducer.State(gallery: second)
        secondReader.readingProgress = 9

        let store = makeAppStore { state in
            state.macReaderSessions.append(MacReaderSession(reader: firstReader))
            state.macReaderSessions.append(MacReaderSession(reader: secondReader))
        }

        await store.send(.onScenePhaseChange(.background))
        await store.finish()

        @Shared(.galleryHistory) var galleryHistory
        #expect(galleryHistory.readingProgress(gid: first.id) == 4)
        #expect(galleryHistory.readingProgress(gid: second.id) == 9)
    }

    @MainActor
    @Test
    func stage1DeepLinkDismissesInWindowReaderBeforePushingDetail() async {
        let openGallery = sampleGallery(id: "509")
        let deepLinkGallery = sampleGallery(id: "510")
        var openReader = ReadingReducer.State(gallery: openGallery)
        openReader.readingProgress = 6

        let store = makeAppStore { state in
            state.macReaderHostMode = .inWindow
            state.activeInWindowReaderID = openGallery.id
            state.macReaderSessions.append(MacReaderSession(reader: openReader))
            state.tabBarState.macSidebarItem = .frontPage
        }

        await store.send(.presentation(.delegate(.pushDeepLinkGallery(gallery: deepLinkGallery, deepLink: nil))))
        await store.receive(\.macReaderSession)
        await store.skipReceivedActions(strict: false)
        await store.finish()

        #expect(store.state.activeInWindowReaderID == nil)
        #expect(store.state.macReaderSessions[id: openGallery.id] == nil)

        @Shared(.galleryHistory) var galleryHistory
        #expect(galleryHistory.readingProgress(gid: openGallery.id) == 6)

        guard case .gallery(let pushed)? = store.state.macBrowseState.frontPagePath.last else {
            Issue.record("Expected deep-linked gallery pushed onto active macOS browse path")
            return
        }
        #expect(pushed.gid == deepLinkGallery.id)
    }

    @MainActor
    @Test
    func diagnosticErrorInfoRoutesToMacErrorWindow() async {
        let error = ErrorInfo(error: .notFound)
        let store = makeAppStore()

        await store.send(.presentation(.presentErrorInfo(error)))
        await store.receive(\.presentation.delegate.openErrorInfoWindow)
        await store.finish()

        #expect(store.state.activeMacErrorInfo == error)
        #expect(store.state.pendingMacWindowRequest == .errorInfo(error))
    }
}

private extension MacReaderRoutingTests {
    func sampleGallery(id: String) -> Gallery {
        Gallery(
            gid: id,
            token: "token-\(id)",
            title: "Gallery \(id)",
            rating: 4,
            tags: [],
            category: .doujinshi,
            uploader: "Uploader",
            pageCount: 15,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil
        )
    }

    func makeDownload(for gallery: Gallery) -> DownloadedGallery {
        DownloadedGallery(
            manifest: DownloadManifest(
                gid: gallery.gid, host: .ehentai, token: gallery.token,
                title: gallery.title, jpnTitle: nil, category: .manga, language: .english,
                remoteCoverURL: nil, uploader: nil, tags: [], postedDate: .distantPast, rating: 4,
                pages: [1: "h1", 2: "h2"]
            ),
            folderURL: URL(filePath: "/tmp/mac-reader-routing-\(gallery.gid)"),
            folderName: gallery.gid,
            localCoverURL: nil,
            localPageURLs: [:],
            modificationDate: nil,
            displayStatus: .completed
        )
    }

    @MainActor
    func makeAppStore(
        prepare: (inout AppReducer.State) -> Void = { _ in },
        configureDependencies: (inout DependencyValues) -> Void = { _ in }
    ) -> TestStoreOf<AppReducer> {
        var initialState = AppReducer.State()
        initialState.presentationState = PresentationReducer.State(usesMacWindowRouting: true)
        initialState.settingState.hasLoadedInitialSetting = true
        prepare(&initialState)

        let store = TestStore(
            initialState: initialState,
            reducer: AppReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.appLaunchAutomationClient = .none
                $0.cookieClient = .noop
                $0.date = .constant(Date(timeIntervalSince1970: 0))
                $0.downloadClient = .noop
                $0.hapticsClient = .noop
                $0.logsClient = .noop
                $0.userDefaultsClient = .noop
                $0.uuid = .incrementing
                configureDependencies(&$0)
            }
        )
        store.exhaustivity = .off(showSkippedAssertions: false)
        return store
    }
}
