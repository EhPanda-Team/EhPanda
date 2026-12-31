#if os(macOS)
import AppKit
#endif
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
import FavoritesClient
import FavoritesFeature
import Foundation
import GalleryClient
import GalleryFeature
import HapticsClient
import HomeFeature
import LogsClient
@testable import ReadingFeature
import SearchFeature
import SettingFeature
import Sharing
import Testing
import TestingSupport
@testable import UserDefaultsClient

@Suite(.isolatedAppStorage)
struct MacCommandsTests {
    @MainActor
    @Test
    func tabSelectionShortcutsSwitchSidebarAndBlockDuringFirstLaunchOrModal() async {
        let lockedStore = makeAppStore(unlocked: false)
        await lockedStore.send(.macCommandSelectTab(.favorites))
        await lockedStore.finish()
        #expect(lockedStore.state.tabBarState.macSidebarItem == .home)

        let store = makeAppStore()
        #expect(store.state.canSelectMacSidebarTab)

        await store.send(.macCommandSelectTab(.search))
        await store.receive(\.tabBar)
        await store.skipInFlightEffects(strict: false)
        #expect(store.state.tabBarState.macSidebarItem == .search)

        await store.send(.macCommandSelectTab(.favorites))
        await store.receive(\.tabBar)
        await store.skipInFlightEffects(strict: false)
        #expect(store.state.tabBarState.macSidebarItem == .favorites)

        await store.send(.macCommandSelectTab(.downloads))
        await store.receive(\.tabBar)
        await store.skipInFlightEffects(strict: false)
        #expect(store.state.tabBarState.macSidebarItem == .downloads)

        await store.send(.macCommandSelectTab(.home))
        await store.receive(\.tabBar)
        await store.skipInFlightEffects(strict: false)
        #expect(store.state.tabBarState.macSidebarItem == .home)

        let modalStore = makeAppStore { state in
            state.presentationState.destination = .errorInfo(ErrorInfo(error: .notFound))
        }
        #expect(!modalStore.state.canSelectMacSidebarTab)
        await modalStore.send(.macCommandSelectTab(.downloads))
        await modalStore.finish()
        #expect(modalStore.state.tabBarState.macSidebarItem == .home)
    }

    @MainActor
    @Test
    func activeTabIsolationPreventsHiddenFavoritesGalleryFromReceivingCommands() async {
        let hiddenGallery = sampleGallery(id: "701")
        var galleryState = GalleryReducer.State(gallery: hiddenGallery, usesMacWindowRouting: true)
        galleryState.galleryDetail = .preview
        galleryState.downloadFolders = ["Default"]

        let store = makeAppStore { state in
            state.tabBarState.macSidebarItem = .favorites
            state.favoritesState.path.append(.gallery(galleryState))
        }
        #expect(store.state.activeMacGalleryState?.gid == hiddenGallery.id)

        await store.send(.macCommandSelectTab(.home))
        await store.receive(\.tabBar)
        await store.skipInFlightEffects(strict: false)

        #expect(store.state.tabBarState.macSidebarItem == .home)
        #expect(store.state.activeMacGalleryState == nil)

        await store.send(.macCommandGalleryRead)
        await store.send(.macCommandGalleryDownload(forReaderGID: nil))
        await store.send(.macCommandGalleryFavorite(forReaderGID: nil))
        await store.finish()

        #expect(store.state.macReaderSessions.isEmpty)
        if case .gallery(let detail)? = store.state.favoritesState.path.last {
            #expect(detail.macOpenDownloadMenuRequestID == 0)
            #expect(detail.macOpenFavoriteMenuRequestID == 0)
            #expect(!detail.isPreparingDownload)
        } else {
            Issue.record("Expected hidden gallery to remain intact in favorites stack")
        }
    }

    @MainActor
    @Test
    func reloadAndFindEligibilityAcrossDestinationsAndLoadingStates() async {
        let homeStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .home
        }
        #expect(homeStore.state.canReloadMainWindow(isSignedIn: true))
        #expect(!homeStore.state.canFocusMainWindowFind)

        let searchRootStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .search
        }
        #expect(!searchRootStore.state.canReloadMainWindow(isSignedIn: true))
        #expect(searchRootStore.state.canFocusMainWindowFind)
        await searchRootStore.send(.macCommandTriggerFind)
        #expect(searchRootStore.state.macFindTriggerID == 1)

        let historyStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .history
        }
        #expect(!historyStore.state.canReloadMainWindow(isSignedIn: true))
        #expect(historyStore.state.canFocusMainWindowFind)

        let searchResultsStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .search
            state.searchRootState.path.append(.search(SearchReducer.State(keyword: "test")))
        }
        #expect(searchResultsStore.state.canReloadMainWindow(isSignedIn: true))
        #expect(searchResultsStore.state.canFocusMainWindowFind)

        let detailSearchStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .frontPage
            state.macBrowseState.frontPagePath.append(.gallerySearch(GallerySearchReducer.State(keyword: "tag")))
        }
        #expect(detailSearchStore.state.canReloadMainWindow(isSignedIn: true))
        #expect(detailSearchStore.state.canFocusMainWindowFind)

        let loadingDetailStore = makeAppStore { state in
            var detail = GalleryReducer.State(gallery: sampleGallery(id: "702"), usesMacWindowRouting: true)
            detail.loadingState = .loading
            state.tabBarState.macSidebarItem = .frontPage
            state.macBrowseState.frontPagePath.append(.gallery(detail))
        }
        #expect(!loadingDetailStore.state.canReloadMainWindow(isSignedIn: true))
        #expect(!loadingDetailStore.state.canFocusMainWindowFind)

        let signedOutFavoritesStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .favorites
        }
        #expect(!signedOutFavoritesStore.state.canReloadMainWindow(isSignedIn: false))
        #expect(signedOutFavoritesStore.state.canReloadMainWindow(isSignedIn: true))

        let refreshed = LockIsolated(false)
        let downloadsStore = makeAppStore(
            prepare: { state in
                state.tabBarState.macSidebarItem = .downloads
                state.downloadsState.loadingState = .idle
            },
            configureDependencies: {
                $0.downloadClient.refreshDownloads = { refreshed.setValue(true) }
            }
        )
        #expect(downloadsStore.state.canReloadMainWindow(isSignedIn: false))
        await downloadsStore.send(.macCommandReloadMainWindow)
        await downloadsStore.receive(\.downloads.refreshDownloads)
        await downloadsStore.skipReceivedActions(strict: false)
        await downloadsStore.finish()
        #expect(refreshed.value)
    }

    @MainActor
    @Test
    func openGalleryFromClipboardIgnoresChangeCountDismissesStage1AndHandlesErrors() async throws {
        let validURL = try #require(URL(string: "https://e-hentai.org/g/703/abcdef0123/"))
        let existingReaderGallery = sampleGallery(id: "704")
        var readerState = ReadingReducer.State(gallery: existingReaderGallery)
        readerState.readingProgress = 6

        let store = makeAppStore(
            prepare: { state in
                state.macReaderHostMode = .inWindow
                state.activeInWindowReaderID = existingReaderGallery.id
                state.macReaderSessions.append(MacReaderSession(reader: readerState))
                state.tabBarState.macSidebarItem = .favorites
            },
            configureDependencies: {
                $0.clipboardClient = .init(
                    url: { validURL },
                    changeCount: { 42 },
                    saveText: { _ in },
                    saveImage: { _, _ in },
                    saveImageData: { _ in false }
                )
                $0.userDefaultsClient = .init(
                    getValue: { _ in 42 },
                    setValue: { _, _ in }
                )
            }
        )

        await store.send(.macCommandOpenGalleryFromClipboard)
        await store.receive(\.macReaderSession)
        await store.receive(\.presentation.openGalleryFromClipboard)
        await store.receive(\.presentation.handleDeepLink)
        await store.receive(\.presentation.fetchGallery)
        await store.skipInFlightEffects(strict: false)

        #if os(macOS)
        #expect(store.state.pendingMacWindowRequest == .mainWindow)
        #else
        #expect(store.state.pendingMacWindowRequest == nil)
        #endif
        #expect(store.state.activeInWindowReaderID == nil)
        #expect(store.state.macReaderSessions[id: existingReaderGallery.id] == nil)

        @Shared(.galleryHistory) var galleryHistory
        #expect(galleryHistory.readingProgress(gid: existingReaderGallery.id) == 6)

        let emptyClipboardStore = makeAppStore(
            configureDependencies: {
                $0.clipboardClient = .noop
            }
        )
        await emptyClipboardStore.send(.macCommandOpenGalleryFromClipboard)
        await emptyClipboardStore.receive(\.presentation.openGalleryFromClipboard)
        await emptyClipboardStore.finish()

        #expect(
            emptyClipboardStore.state.presentationState.toast
                == .error(ErrorInfo(error: .unsupportedDeepLink, context: .unsupportedLink()))
        )

        let invalidURL = try #require(URL(string: "https://example.com/not-a-gallery"))
        let invalidClipboardStore = makeAppStore(
            configureDependencies: {
                $0.clipboardClient = .init(
                    url: { invalidURL },
                    changeCount: { 1 },
                    saveText: { _ in },
                    saveImage: { _, _ in },
                    saveImageData: { _ in false }
                )
            }
        )
        await invalidClipboardStore.send(.macCommandOpenGalleryFromClipboard)
        await invalidClipboardStore.receive(\.presentation.openGalleryFromClipboard)
        await invalidClipboardStore.receive(\.presentation.handleDeepLink)
        await invalidClipboardStore.finish()

        #expect(
            invalidClipboardStore.state.presentationState.toast
                == .error(ErrorInfo(error: .unsupportedDeepLink, context: .unsupportedLink(url: invalidURL)))
        )
    }

    @MainActor
    @Test
    func stage1CloseOverlayPreservesMainWindowNavigationStack() async {
        let gallery = sampleGallery(id: "705")
        var detail = GalleryReducer.State(gallery: gallery, usesMacWindowRouting: true)
        detail.galleryDetail = .preview
        var reader = ReadingReducer.State(gallery: gallery)
        reader.readingProgress = 4

        let store = makeAppStore { state in
            state.macReaderHostMode = .inWindow
            state.activeInWindowReaderID = gallery.id
            state.macReaderSessions.append(MacReaderSession(reader: reader))
            state.tabBarState.macSidebarItem = .home
            state.homeState.path.append(.gallery(.gallery(detail)))
        }
        #expect(!store.state.canSelectMacSidebarTab)
        #expect(!store.state.canFocusMainWindowFind)
        #expect(store.state.activeMacGalleryState == nil)

        await store.send(.closeActiveInWindowReader)
        await store.receive(\.macReaderSession)
        await store.receive(\.home)
        await store.finish()

        #expect(store.state.activeInWindowReaderID == nil)
        #expect(store.state.macReaderSessions.isEmpty)
        #expect(store.state.homeState.path.count == 1)
        #expect(store.state.activeMacGalleryState?.gid == gallery.id)
    }

    @MainActor
    @Test
    func galleryDownloadFavoriteCopyLinkAndReadCommands() async throws {
        let galleryURL = try #require(URL(string: "https://e-hentai.org/g/706/abcdef0123/"))
        let gallery = sampleGallery(id: "706", url: galleryURL)
        let enqueuedFolder = LockIsolated<String?>(nil)
        let copiedText = LockIsolated<String?>(nil)
        let unfavoritedGID = LockIsolated<String?>(nil)

        var multiFolderDetail = GalleryReducer.State(gallery: gallery, usesMacWindowRouting: true)
        multiFolderDetail.galleryDetail = .preview
        multiFolderDetail.galleryDetail?.isFavorited = false
        multiFolderDetail.downloadFolders = ["Default", "Manga"]

        let multiFolderStore = makeAppStore(
            prepare: { state in
                state.tabBarState.macSidebarItem = .frontPage
                state.macBrowseState.frontPagePath.append(.gallery(multiFolderDetail))
            },
            configureDependencies: {
                $0.cookieClient = .previewLoggedIn
            }
        )
        await multiFolderStore.send(.macCommandGalleryDownload(forReaderGID: nil))
        await multiFolderStore.receive(\.macBrowse.frontPagePath)
        await multiFolderStore.finish()

        if case .gallery(let updated)? = multiFolderStore.state.macBrowseState.frontPagePath.last {
            #expect(updated.macOpenDownloadMenuRequestID == 1)
        } else {
            Issue.record("Expected updated gallery detail on frontPagePath")
        }

        await multiFolderStore.send(.macCommandGalleryFavorite(forReaderGID: nil))
        await multiFolderStore.receive(\.macBrowse.frontPagePath)
        await multiFolderStore.finish()

        if case .gallery(let updated)? = multiFolderStore.state.macBrowseState.frontPagePath.last {
            #expect(updated.macOpenFavoriteMenuRequestID == 1)
        } else {
            Issue.record("Expected updated gallery detail for favorite menu")
        }

        var singleFolderDetail = GalleryReducer.State(gallery: gallery, usesMacWindowRouting: true)
        singleFolderDetail.galleryDetail = .preview
        singleFolderDetail.downloadFolders = ["SoloFolder"]
        singleFolderDetail.galleryDetail?.isFavorited = true

        let singleFolderStore = makeAppStore(
            prepare: { state in
                state.tabBarState.macSidebarItem = .frontPage
                state.macBrowseState.frontPagePath.append(.gallery(singleFolderDetail))
            },
            configureDependencies: {
                $0.cookieClient = .previewLoggedIn
                $0.clipboardClient = .init(
                    url: { nil },
                    changeCount: { 0 },
                    saveText: { copiedText.setValue($0) },
                    saveImage: { _, _ in },
                    saveImageData: { _ in false }
                )
                $0.downloadClient.enqueue = { payload in
                    enqueuedFolder.setValue(payload.folderName)
                }
                $0.favoritesClient.removeFavorites = { _, gids in
                    unfavoritedGID.setValue(gids.first)
                }
            }
        )

        await singleFolderStore.send(.macCommandGalleryDownload(forReaderGID: nil))
        await singleFolderStore.skipReceivedActions(strict: false)
        await singleFolderStore.finish()
        #expect(enqueuedFolder.value == "SoloFolder")

        await singleFolderStore.send(.macCommandGalleryFavorite(forReaderGID: nil))
        await singleFolderStore.skipReceivedActions(strict: false)
        await singleFolderStore.finish()
        #expect(unfavoritedGID.value == gallery.id)

        await singleFolderStore.send(.macCommandGalleryCopyLink(url: galleryURL, readerGID: nil))
        await singleFolderStore.finish()
        #expect(copiedText.value == galleryURL.absoluteString)
        #expect(singleFolderStore.state.presentationState.toast == .copiedToClipboardSucceeded)

        await singleFolderStore.send(.macCommandGalleryRead)
        await singleFolderStore.skipReceivedActions(strict: false)
        await singleFolderStore.skipInFlightEffects(strict: false)
        #expect(singleFolderStore.state.macReaderSessions[id: gallery.id] != nil)
    }

    @MainActor
    @Test
    func readerWindowCommandsFavoriteDefaultSlotAndShowDiagnosticErrorToast() async throws {
        let galleryURL = try #require(URL(string: "https://e-hentai.org/g/707/abcdef0123/"))
        let gallery = sampleGallery(id: "707", url: galleryURL)
        let addedSlot = LockIsolated<Int?>(nil)

        let store = makeAppStore(
            prepare: { state in
                state.macReaderSessions.append(MacReaderSession(reader: ReadingReducer.State(gallery: gallery)))
            },
            configureDependencies: {
                $0.cookieClient = .previewLoggedIn
                $0.favoritesClient.addFavorite = { _, _, _, slot in
                    addedSlot.setValue(slot)
                }
            }
        )

        await store.send(.macCommandGalleryFavorite(forReaderGID: gallery.id))
        await store.receive(\.macCommandReaderFavoriteDone)
        await store.skipReceivedActions(strict: false)
        await store.finish()

        #expect(addedSlot.value == 0)
        #expect(store.state.isMacReaderGalleryFavorited(gid: gallery.id))

        let failingGalleryURL = try #require(URL(string: "https://e-hentai.org/g/708/abcdef0123/"))
        let failingGallery = sampleGallery(id: "708", url: failingGalleryURL)
        let failingStore = makeAppStore(
            prepare: { state in
                state.macReaderSessions.append(MacReaderSession(reader: ReadingReducer.State(gallery: failingGallery)))
            },
            configureDependencies: {
                $0.cookieClient = .previewLoggedIn
                $0.favoritesClient.addFavorite = { _, _, _, _ throws(AppError) in
                    throw AppError.networkingFailed
                }
            }
        )
        await failingStore.send(.macCommandGalleryFavorite(forReaderGID: failingGallery.id))
        await failingStore.receive(\.macCommandReaderFavoriteDone)
        await failingStore.finish()

        #expect(
            failingStore.state.macReaderSessions[id: failingGallery.id]?.reader.toast
                == .favoritesFailure(.add, gid: failingGallery.id, error: .networkingFailed)
        )
    }

    @MainActor
    @Test
    func selectAllDownloadsCommandRespectsActiveDownloadsTabAndPopulatedList() async {
        let store = makeAppStore { state in
            state.tabBarState.macSidebarItem = .downloads
            state.downloadsState.loadingState = .idle
            state.downloadsState.downloads = [
                .init(
                    manifest: .init(
                        gid: "801", host: .ehentai, token: "", title: "First", jpnTitle: nil,
                        category: .doujinshi, language: .english, remoteCoverURL: nil,
                        uploader: nil, tags: [], postedDate: .now, rating: 4, pages: [1: "1.jpg"]
                    ),
                    folderURL: .mock, folderName: "Default", localCoverURL: nil,
                    localPageURLs: [:], modificationDate: .now, displayStatus: .completed
                ),
                .init(
                    manifest: .init(
                        gid: "802", host: .ehentai, token: "", title: "Second", jpnTitle: nil,
                        category: .doujinshi, language: .english, remoteCoverURL: nil,
                        uploader: nil, tags: [], postedDate: .now, rating: 4, pages: [1: "1.jpg"]
                    ),
                    folderURL: .mock, folderName: "Default", localCoverURL: nil,
                    localPageURLs: [:], modificationDate: .now, displayStatus: .completed
                )
            ]
        }
        #expect(store.state.canSelectAllMacDownloads)

        await store.send(.macCommandSelectAllDownloads)
        await store.receive(\.downloads.selectAllVisible)
        await store.finish()
        #expect(store.state.downloadsState.selection.selectedIDs == ["801", "802"])

        let homeStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .home
        }
        #expect(!homeStore.state.canSelectAllMacDownloads)
    }

    #if os(macOS)
    @Test
    func selectAllMonitorInterceptsCommandAOnlyWhenGridActiveAndNotEditingText() {
        let ready = MacSelectAllMonitor.InterceptionContext(
            isKeyWindow: true,
            hasAttachedSheet: false,
            isEditingText: false,
            canSelectAll: true
        )
        #expect(
            MacSelectAllMonitor.shouldInterceptSelectAll(
                charactersIgnoringModifiers: "a",
                modifierFlags: .command,
                context: ready
            )
        )
        #expect(
            !MacSelectAllMonitor.shouldInterceptSelectAll(
                charactersIgnoringModifiers: "a",
                modifierFlags: .command,
                context: .init(isKeyWindow: true, hasAttachedSheet: false, isEditingText: true, canSelectAll: true)
            )
        )
        #expect(
            !MacSelectAllMonitor.shouldInterceptSelectAll(
                charactersIgnoringModifiers: "a",
                modifierFlags: .command,
                context: .init(isKeyWindow: false, hasAttachedSheet: false, isEditingText: false, canSelectAll: true)
            )
        )
        #expect(
            !MacSelectAllMonitor.shouldInterceptSelectAll(
                charactersIgnoringModifiers: "a",
                modifierFlags: .command,
                context: .init(isKeyWindow: true, hasAttachedSheet: true, isEditingText: false, canSelectAll: true)
            )
        )
        #expect(
            !MacSelectAllMonitor.shouldInterceptSelectAll(
                charactersIgnoringModifiers: "a",
                modifierFlags: [.command, .shift],
                context: ready
            )
        )
        #expect(
            !MacSelectAllMonitor.shouldInterceptSelectAll(
                charactersIgnoringModifiers: "c",
                modifierFlags: .command,
                context: ready
            )
        )
        #expect(
            !MacSelectAllMonitor.shouldInterceptSelectAll(
                charactersIgnoringModifiers: "a",
                modifierFlags: .command,
                context: .init(isKeyWindow: true, hasAttachedSheet: false, isEditingText: false, canSelectAll: false)
            )
        )
        #expect(
            MacSelectAllMonitor.shouldInterceptCopySelection(
                charactersIgnoringModifiers: "c",
                modifierFlags: .command,
                context: ready
            )
        )
        #expect(
            !MacSelectAllMonitor.shouldInterceptCopySelection(
                charactersIgnoringModifiers: "c",
                modifierFlags: .command,
                context: .init(isKeyWindow: true, hasAttachedSheet: false, isEditingText: true, canSelectAll: true)
            )
        )
        #expect(
            !MacSelectAllMonitor.shouldInterceptCopySelection(
                charactersIgnoringModifiers: "c",
                modifierFlags: [.command, .shift],
                context: ready
            )
        )
    }

    @MainActor
    @Test
    func canSelectAllMacGalleryGridCoversEveryGalleryGridPageAndExcludesNonGrids() {
        let sample = sampleGallery(id: "901")

        let frontPageStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .frontPage
            state.macBrowseState.frontPage.galleries = [sample]
        }
        #expect(frontPageStore.state.canSelectAllMacGalleryGrid)

        let popularStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .popular
            state.macBrowseState.popular.galleries = [sample]
        }
        #expect(popularStore.state.canSelectAllMacGalleryGrid)

        let watchedStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .watched
            state.macBrowseState.watched.galleries = [sample]
        }
        #expect(watchedStore.state.canSelectAllMacGalleryGrid)

        let toplistsStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .toplists
            state.macBrowseState.toplists.rawGalleries[state.macBrowseState.toplists.type] = [sample]
        }
        #expect(toplistsStore.state.canSelectAllMacGalleryGrid)

        let historyStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .history
            state.macBrowseState.history.galleries = [sample]
        }
        #expect(historyStore.state.canSelectAllMacGalleryGrid)

        let favoritesStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .favorites
            state.favoritesState.rawGalleries[state.favoritesState.favoritesIndex] = [sample]
        }
        #expect(favoritesStore.state.canSelectAllMacGalleryGrid)

        var searchState = SearchReducer.State(keyword: "test")
        searchState.galleries = [sample]
        searchState.loadingState = .idle
        let searchResultsStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .search
            state.searchRootState.path.append(.search(searchState))
        }
        #expect(searchResultsStore.state.canSelectAllMacGalleryGrid)

        let emptyHomeStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .home
        }
        #expect(!emptyHomeStore.state.canSelectAllMacGalleryGrid)

        let emptyFrontPageStore = makeAppStore { state in
            state.tabBarState.macSidebarItem = .frontPage
            state.macBrowseState.frontPage.galleries = []
        }
        #expect(!emptyFrontPageStore.state.canSelectAllMacGalleryGrid)
    }
    #endif
}

private extension MacCommandsTests {
    func sampleGallery(id: String, url: URL? = nil) -> Gallery {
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
            galleryURL: url
        )
    }

    @MainActor
    func makeAppStore(
        unlocked: Bool = true,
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
                setting.ageDeclarationVersion = unlocked ? AgeDeclaration.currentVersion : 0
                setting.analyticsLevel = unlocked ? .minimal : nil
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
