import AnalyticsClient
@testable import AppFeature
import AppLaunchAutomationClient
import ApplicationClient
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import DFClient
import DownloadClient
import DownloadsFeature
import EhSettingClient
import FileClient
import Foundation
import HapticsClient
import HomeFeature
import LibraryClient
import LogsClient
import MyTagsClient
import SettingFeature
import SwiftUI
import Testing
import TestingSupport
import UserDefaultsClient

// `@MainActor` here is compiler-required, not stylistic: the annotated cases build a TCA
// `TestStore`, whose `init` and `state` accessor are main-actor-isolated. The unannotated
// cases deliberately stay nonisolated so they keep running concurrently rather than being
// hopped onto the main actor by a suite-wide annotation.
@Suite(.isolatedAppStorage)
struct DownloadAutomationTests: DownloadFeatureTestCase {
    @MainActor
    @Test
    func testAppForegroundReturnReconcilesDownloads() async {
        let reconcileCount = LockedBox(0)
        var initialState = AppReducer.State()
        initialState.settingState.hasLoadedInitialSetting = true
        // Past the age wall, so every phase reaches the download client (18-02's gate).
        initialState.settingState.$setting.withLock({ $0.ageDeclarationVersion = AgeDeclaration.currentVersion })

        let store = TestStore(
            initialState: initialState,
            reducer: AppReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.appLaunchAutomationClient = .none
                $0.cookieClient = .noop
                $0.logsClient = .noop
                $0.continuousClock = TestClock()
                $0.date = .constant(.init(timeIntervalSince1970: 0))
                $0.downloadClient = DownloadClient()
                $0.downloadClient.observeDownloads = { .init { $0.finish() } }
                $0.downloadClient.fetchDownloads = { [] }
                $0.downloadClient.fetchDownload = { _ in nil }
                $0.downloadClient.reconcileDownloads = {
                    reconcileCount.value += 1
                }
                $0.downloadClient.refreshDownloads = {}
                // Every scene-phase change reports where a page transfer would be created, and
                // this case drives four of them.
                $0.downloadClient.setIsInBackground = { _ in }
                $0.downloadClient.enqueue = { _ in }
                $0.downloadClient.togglePause = { _ in }
                $0.downloadClient.retry = { _, _ in }
                $0.downloadClient.delete = { _ in }
                $0.downloadClient.loadManifest = { _ in throw AppError.notFound }
            }
        )
        store.exhaustivity = .off

        // iOS always interposes .inactive on both edges of a background cycle:
        // .active -> .inactive -> .background -> .inactive -> .active. The
        // reconcile must survive the trailing .inactive and fire exactly once.
        await store.send(.onScenePhaseChange(.inactive)) {
            $0.scenePhase = .inactive
        }
        await store.send(.onScenePhaseChange(.background)) {
            $0.scenePhase = .background
            $0.hasEnteredBackground = true
        }
        await store.send(.onScenePhaseChange(.inactive)) {
            $0.scenePhase = .inactive
        }
        await store.send(.onScenePhaseChange(.active)) {
            $0.scenePhase = .active
            $0.hasEnteredBackground = false
        }
        #expect(reconcileCount.value == 1)

        // Foreground return starts the always-on activity-logs pump; background
        // again to cancel it so no effect is left in flight at finish().
        await store.send(.onScenePhaseChange(.background))
        await store.finish()
    }

    @Test
    func testAppLaunchAutomationResolveParsesGalleryURLAndCookies() {
        let automation = AppLaunchAutomation.resolve(environment: [
            "EHPANDA_AUTOMATION_TAB": "downloads",
            "EHPANDA_AUTOMATION_AUTO_DOWNLOAD_GID": "1394965",
            "EHPANDA_AUTOMATION_DOWNLOAD_FOLDER": " UI Tests ",
            "EHPANDA_AUTOMATION_GALLERY_URL": "https://e-hentai.org/g/1394965/56c35114b6/",
            "EHPANDA_AUTOMATION_IPB_MEMBER_ID": "4172984",
            "EHPANDA_AUTOMATION_IPB_PASS_HASH": "pass-hash",
            "EHPANDA_AUTOMATION_IGNEOUS": "igneous-value"
        ])

        #expect(automation?.initialTab == .library)
        #expect(automation?.initialLibraryGroup == .downloads(.all))
        #expect(automation?.autoDownloadGID == "1394965")
        #expect(automation?.downloadFolderName == "UI Tests")
        #expect(
            automation?.galleryURL == URL(string: "https://e-hentai.org/g/1394965/56c35114b6/")
        )
        #expect(automation?.loginCookies?.memberID == "4172984")
        #expect(automation?.loginCookies?.passHash == "pass-hash")
        #expect(automation?.loginCookies?.igneous == "igneous-value")
    }

    @Test
    func testImportAutomationCookiesClearsStaleIgneousAndUsesSessionCookies() {
        let cookieClient = CookieClient.testing()
        cookieClient.clearAll()
        defer { cookieClient.clearAll() }

        cookieClient.setOrEditCookie(
            for: Defaults.URL.exhentai,
            key: Defaults.Cookie.igneous,
            value: "stale-igneous"
        )

        cookieClient.importAutomationCookies(
            memberID: "4172984",
            passHash: "pass-hash",
            igneous: nil
        )

        let exCookies = cookieClient.cookies(for: Defaults.URL.exhentai)
        let memberCookie = exCookies.first(where: { $0.name == Defaults.Cookie.ipbMemberId })
        let passHashCookie = exCookies.first(where: { $0.name == Defaults.Cookie.ipbPassHash })
        let igneousCookie = exCookies.first(where: { $0.name == Defaults.Cookie.igneous })

        #expect(memberCookie?.value == "4172984")
        #expect(passHashCookie?.value == "pass-hash")
        #expect(memberCookie?.isSessionOnly == true)
        #expect(passHashCookie?.isSessionOnly == true)
        #expect(igneousCookie == nil)
        #expect(cookieClient.didLogin)
        #expect(cookieClient.shouldFetchIgneous)
    }

    @Test
    func testSyncExCookiesPreservesSiblingHostLoginCookies() {
        let cookieClient = CookieClient.testing()
        cookieClient.clearAll()
        defer { cookieClient.clearAll() }

        cookieClient.setOrEditCookie(
            for: Defaults.URL.exhentai, key: Defaults.Cookie.ipbMemberId, value: "4172984"
        )
        cookieClient.setOrEditCookie(
            for: Defaults.URL.exhentai, key: Defaults.Cookie.ipbPassHash, value: "pass-hash"
        )

        // Syncing exhentai.org's cookies onto the sibling host s.exhentai.org must not disturb the
        // exhentai.org cookies (regression: a suffix domain match used to delete them).
        cookieClient.syncExCookies()

        let exCookies = cookieClient.cookies(for: Defaults.URL.exhentai)
        #expect(exCookies.first(where: { $0.name == Defaults.Cookie.ipbMemberId })?.value == "4172984")
        #expect(exCookies.first(where: { $0.name == Defaults.Cookie.ipbPassHash })?.value == "pass-hash")
    }

    @MainActor
    @Test
    func testRunLaunchAutomationFallsBackToInitialTabWhenGalleryURLIsUnhandleable() async {
        let automation = AppLaunchAutomation(
            initialTab: .library,
            initialLibraryGroup: .downloads(.all),
            autoDownloadGID: nil,
            downloadFolderName: nil,
            loginCookies: nil,
            galleryURL: URL(string: "https://example.com/not-a-gallery")
        )
        var initialState = AppReducer.State()
        initialState.settingState.hasLoadedInitialSetting = true
        initialState.windowSizeClasses = .init(horizontal: .compact, vertical: .regular)

        let store = TestStore(
            initialState: initialState,
            reducer: AppReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.appLaunchAutomationClient = appLaunchAutomationClient(automation)
                $0.cookieClient = .noop
                $0.hapticsClient = .noop
                $0.downloadClient = .noop
            }
        )

        await store.send(.runLaunchAutomation) {
            $0.didRunLaunchAutomation = true
        }
        await store.receive(\.tabBar.setTabBarItemType, .library) {
            $0.tabBarState.tabBarItemType = .library
            $0.tabBarState.macSidebarItem = .favorites
        }
        await store.receive(\.downloads.fetchFolders)
        await store.receive(\.library.select, .downloads(.all)) {
            $0.libraryState.selection = .downloads(.all)
        }
        await store.receive(\.downloads.binding)
        await store.receive(\.library.syncFromSources)
        // Landing on the tab is what starts it now; the load itself is asserted in
        // `DownloadsPresentationLifecycleTests`.
        await store.receive(\.downloads.onPresented) {
            $0.downloadsState.hasLoadedInitialDownloads = true
        }
        store.exhaustivity = .off
        await store.finish()
    }

    @MainActor
    @Test
    func testLaunchFinishImportsAutomationCookiesBeforeLoadingSettings() async {
        let cookieClient = CookieClient.testing()
        let automation = AppLaunchAutomation(
            initialTab: nil,
            autoDownloadGID: nil,
            downloadFolderName: nil,
            loginCookies: .init(
                memberID: "4172984",
                passHash: "pass-hash",
                igneous: nil
            ),
            galleryURL: nil
        )

        // Past the age wall, so the launch loads the settings itself (18-02's gate).
        let initialState = AppReducer.State()
        initialState.settingState.$setting.withLock({ $0.ageDeclarationVersion = AgeDeclaration.currentVersion })

        let store = TestStore(
            initialState: initialState,
            reducer: AppReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.appLaunchAutomationClient = appLaunchAutomationClient(automation)
                $0.cookieClient = cookieClient
                $0.hapticsClient = .noop
                $0.homeClient = .noop
                $0.applicationClient = .noop
                $0.userDefaultsClient = .noop
                $0.libraryClient = .noop
                $0.fileClient = .noop
                $0.dfClient = .noop
                $0.logsClient = .noop
                // The signed-in launch also fetches My Tags, failed here as an offline device would fail it.
                $0.myTagsClient = .failing(.networkingFailed)
                $0.ehSettingClient = .failing(.networkingFailed)
                // The launch effect also subscribes to the continued-session liveness stream, whose
                // no-op value finishes immediately and leaves the pump's background rule inert here.
                $0.downloadClient = .noop
                $0.continuousClock = TestClock()
                $0.date = .constant(.init(timeIntervalSince1970: 0))
            }
        )
        store.exhaustivity = .off

        // The launch effect imports the automation cookies and only then sends
        // loadUserSettings, so receiving it proves the import already ran. Assert
        // on `didLogin` (backed by the imported e-hentai auth cookies) rather than
        // the transient `shouldFetchIgneous`, which loadUserSettings itself consumes
        // by kicking off an igneous fetch. Left in flight (with the log pump) at
        // deinit: the login cascade's network effects, which the store cancels.
        await store.send(.appDelegate(.onLaunchFinish))
        await store.receive(\.setting.loadUserSettings)
        #expect(cookieClient.didLogin)
    }

    @MainActor
    @Test
    func testLoadUserSettingsDefersExLaunchAutomationUntilIgneousArrives() async throws {
        let cookieClient = CookieClient.testing(
            memberID: "4172984",
            passHash: "pass-hash",
            igneous: nil
        )
        let automation = AppLaunchAutomation(
            initialTab: nil,
            autoDownloadGID: nil,
            downloadFolderName: nil,
            loginCookies: nil,
            galleryURL: URL(string: "https://exhentai.org/g/1394965/56c35114b6/")
        )
        var initialState = AppReducer.State()
        initialState.windowSizeClasses = .init(horizontal: .compact, vertical: .regular)

        let store = TestStore(
            initialState: initialState,
            reducer: AppReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.appLaunchAutomationClient = appLaunchAutomationClient(automation)
                $0.cookieClient = cookieClient
                $0.hapticsClient = .noop
                $0.homeClient = .noop
                $0.applicationClient = .noop
                $0.userDefaultsClient = .noop
                $0.libraryClient = .noop
                $0.fileClient = .noop
                $0.dfClient = .noop
            }
        )
        store.exhaustivity = .off

        await store.send(.setting(.loadUserSettingsDone))
        #expect(store.state.didRunLaunchAutomation == false)
        #expect(store.state.isAwaitingIgneousForLaunchAutomation)

        let response = try #require(HTTPURLResponse(
            url: Defaults.URL.exhentai,
            statusCode: 200,
            httpVersion: nil,
            headerFields: [
                "Set-Cookie": "\(Defaults.Cookie.igneous)=test-igneous"
            ]
        ))
        await store.send(.setting(.fetchIgneousDone(.success(response))))
        await store.receive(\.runLaunchAutomation) {
            $0.didRunLaunchAutomation = true
            $0.isAwaitingIgneousForLaunchAutomation = false
        }
    }

    @MainActor
    @Test
    func testLoadUserSettingsKeepsExLaunchAutomationDeferredWhenIgneousFetchFails() async {
        let cookieClient = CookieClient.testing(
            memberID: "4172984",
            passHash: "pass-hash",
            igneous: nil
        )
        let automation = AppLaunchAutomation(
            initialTab: nil,
            autoDownloadGID: nil,
            downloadFolderName: nil,
            loginCookies: nil,
            galleryURL: URL(string: "https://exhentai.org/g/1394965/56c35114b6/")
        )
        var initialState = AppReducer.State()
        initialState.windowSizeClasses = .init(horizontal: .compact, vertical: .regular)

        let store = TestStore(
            initialState: initialState,
            reducer: AppReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.appLaunchAutomationClient = appLaunchAutomationClient(automation)
                $0.cookieClient = cookieClient
                $0.hapticsClient = .noop
                $0.homeClient = .noop
                $0.applicationClient = .noop
                $0.userDefaultsClient = .noop
                $0.libraryClient = .noop
                $0.fileClient = .noop
                $0.dfClient = .noop
            }
        )
        store.exhaustivity = .off

        await store.send(.setting(.loadUserSettingsDone))
        #expect(store.state.didRunLaunchAutomation == false)
        #expect(store.state.isAwaitingIgneousForLaunchAutomation)

        await store.send(.setting(.fetchIgneousDone(.failure(.networkingFailed))))
        await store.receive(\.setting.igneousRefreshed)
        #expect(store.state.didRunLaunchAutomation == false)
        #expect(store.state.isAwaitingIgneousForLaunchAutomation)
    }
}
