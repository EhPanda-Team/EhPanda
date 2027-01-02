import AnalyticsClient
#if os(macOS)
import AppKit
#endif
@testable import ApplicationClient
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import DFClient
import EhSettingClient
import Foundation
import HapticsClient
import ImageLimitClient
import ImageLimitFeature
import LibraryClient
import LogsClient
import MyTagsClient
@testable import SettingFeature
import Sharing
import Testing
import TestingSupport
import UpdaterClient

@Suite(.isolatedAppStorage)
struct MacSettingsTests {
    @MainActor
    @Test
    func selectMacScreenClearsNestedPathAndInitializesTargetSection() async {
        let storage = InMemoryStorage()
        let cookieClient = CookieClient.testing(memberID: "member-1", passHash: "hash-1")

        await withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            var initialState = SettingReducer.State(usesMacWindowRouting: true)
            initialState.path.append(.blockedUsers(.init()))

            let store = TestStore(initialState: initialState, reducer: SettingReducer.init) {
                $0.analyticsClient = .noop
                $0.codeContributorsClient.fetch = { [] }
                $0.cookieClient = cookieClient
                $0.defaultInMemoryStorage = storage
                $0.imageLimitClient = .noop
                $0.libraryClient = .init(
                    initializeWebImage: {},
                    removeAllCachedImages: {},
                    cachedImage: { _ in nil },
                    cachedImageData: { _ in nil },
                    removeCachedImage: { _ in },
                    isCached: { _ in false },
                    analyzeImageColors: { _ in .none },
                    calculateWebImageDiskCacheSize: { 2048 }
                )
                $0.updaterClient = .noop
            }
            store.exhaustivity = .off

            await store.send(.selectMacScreen(.general)) {
                $0.selectedMacScreen = .general
                $0.path.removeAll()
            }
            await store.receive(\.macGeneral.calculateWebImageDiskCache)
            await store.receive(\.macGeneral.calculateWebImageDiskCacheDone)

            let formatter = ByteCountFormatter()
            formatter.allowedUnits = [.useKB, .useMB, .useGB]
            formatter.allowsNonnumericFormatting = false
            #expect(store.state.macGeneral.diskImageCacheSize == formatter.string(fromByteCount: 2048))

            await store.send(.selectMacScreen(.about)) {
                $0.selectedMacScreen = .about
                $0.path.removeAll()
            }
            await store.receive(\.macAbout.fetchCodeContributors)

            await store.send(.selectMacScreen(.account)) {
                $0.selectedMacScreen = .account
                $0.path.removeAll()
            }
            await store.receive(\.macAccount.onPresented)
            await store.receive(\.macAccount.loadCookies)
            #expect(store.state.macAccount.ehCookiesState.memberID.value.rawValue == "member-1")
            await store.skipInFlightEffects()
        }
    }

    @MainActor
    @Test
    func appActivityLogsNavigateToFileAppRevealsLogsDirectory() async {
        let openedDirectories = LockIsolated<[URL]>([])
        let storage = InMemoryStorage()

        await withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            let store = TestStore(
                initialState: AppActivityLogsReducer.State(),
                reducer: AppActivityLogsReducer.init
            ) {
                $0.applicationClient = .init(
                    openURL: { _ in },
                    openDirectory: { url in
                        openedDirectories.withValue({ $0.append(url) })
                    },
                    hideKeyboard: {},
                    alternateIconName: { nil },
                    setAlternateIconName: { _ in false },
                    setUserInterfaceStyle: { _ in }
                )
                $0.defaultInMemoryStorage = storage
                $0.logsClient = .noop
            }

            await store.send(.navigateToFileApp)
            await store.finish()

            #expect(openedDirectories.value == [FileUtil.logsDirectoryURL])
        }
    }

    @MainActor
    @Test
    func macLoginWindowRoutingOpensStandaloneLoginAndDismissesOnSuccess() async throws {
        let cookieClient = CookieClient.testing()
        let store = TestStore(
            initialState: SettingReducer.State(usesMacWindowRouting: true),
            reducer: SettingReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.cookieClient = cookieClient
            $0.dfClient = .noop
            $0.ehSettingClient = .noop
            $0.hapticsClient = .noop
            $0.imageLimitClient = .noop
            $0.libraryClient = .noop
            $0.myTagsClient = .noop
        }
        store.exhaustivity = .off

        await store.send(.macAccount(.delegate(.pushLogin))) {
            $0.standaloneLogin = .init()
            $0.macLoginWindowRequestID = 1
        }
        await store.receive(\.delegate.openLoginWindow)
        #expect(store.state.path.isEmpty)

        // Failed login keeps the standalone Login window open with an error toast.
        await store.send(.standaloneLogin(.presented(.loginDone(.failure(.loginRejected(nil))))))
        #expect(store.state.standaloneLogin != nil)
        #expect(store.state.standaloneLogin?.toast != nil)

        // Successful login sets credentials, triggers post-login sync, and dismisses the window.
        let loginResponse = try #require(
            HTTPURLResponse(
                url: Defaults.URL.login,
                statusCode: 200,
                httpVersion: nil,
                headerFields: [
                    "Set-Cookie": [
                        "\(Defaults.Cookie.ipbMemberId)=12345; Path=/",
                        "\(Defaults.Cookie.ipbPassHash)=0123456789abcdef0123456789abcdef; Path=/"
                    ].joined(separator: ", ")
                ]
            )
        )
        await store.send(.standaloneLogin(.presented(.loginDone(.success(loginResponse)))))
        await store.receive(\.fetchIgneous)
        await store.receive(\.fetchUserInfo)
        await store.receive(\.fetchFavoriteCategories)
        await store.receive(\.fetchMyTags)
        await store.receive(\.fetchEhProfileIndex)
        await store.receive(\.macAccount.loadCookies)
        await store.receive(\.standaloneLogin.dismiss) {
            $0.standaloneLogin = nil
        }
        await store.receive(\.delegate.dismissLoginWindow)
        await store.finish()
    }

    @MainActor
    @Test
    func macNestedAccountPushKeepsSidebarSelectionAndErrorInfoOpensStandaloneWindow() async {
        var initialState = SettingReducer.State(usesMacWindowRouting: true)
        initialState.standaloneLogin = .init()

        let store = TestStore(initialState: initialState, reducer: SettingReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
        }
        store.exhaustivity = .off

        await store.send(.macAccount(.delegate(.pushBlockedUsers)))
        #expect(store.state.selectedMacScreen == .account)
        #expect(store.state.path.count == 1)
        #expect(store.state.path.last?.is(\.blockedUsers) == true)

        let errorInfo = ErrorInfo(error: .parseFailed, context: [.action: "Login"])
        await store.send(.standaloneLogin(.presented(.presentErrorInfo(errorInfo))))
        await store.receive(\.delegate.openErrorInfoWindow, errorInfo)
        #expect(store.state.standaloneLogin?.destination == nil)
        await store.finish()
    }

    @Test
    func cookieStateDisplayValidityRejectsEmptyNoneExpiredAndMysteryValues() {
        let noneCookie = CookieState(
            key: Defaults.Cookie.ipbMemberId,
            value: CookieValue(rawValue: "", localizedString: "None")
        )
        let expiredCookie = CookieState(
            key: Defaults.Cookie.ipbPassHash,
            value: CookieValue(rawValue: "", localizedString: "Expired")
        )
        let mysteryCookie = CookieState(
            key: Defaults.Cookie.igneous,
            value: CookieValue(rawValue: Defaults.Cookie.mystery, localizedString: "Mystery")
        )
        let whitespaceCookie = CookieState(
            key: Defaults.Cookie.ipbMemberId,
            value: CookieValue(rawValue: "   ", localizedString: "")
        )
        let validCookie = CookieState(
            key: Defaults.Cookie.ipbMemberId,
            value: CookieValue(rawValue: "123456", localizedString: "")
        )

        #expect(!CookieState.empty.isValidForDisplay)
        #expect(!noneCookie.isValidForDisplay)
        #expect(!expiredCookie.isValidForDisplay)
        #expect(!mysteryCookie.isValidForDisplay)
        #expect(!whitespaceCookie.isValidForDisplay)
        #expect(validCookie.isValidForDisplay)
    }

    #if os(macOS)
    @Test
    func aboutMacNavigationTitleJoinsAppNameVersionAndBuildWithoutDashOrPrefix() {
        #expect(
            AboutView.macNavigationTitle(appName: "EhPanda", version: "3.2.0", build: "172")
                == "EhPanda 3.2.0 (172)"
        )
    }

    @MainActor
    @Test
    func settingsWindowConfiguratorPreservesSwiftUIToolbarOwnershipAndAppliesUnifiedStyle() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 800, height: 600),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: true
        )
        window.toolbar = nil
        window.toolbarStyle = .preference

        MacSettingsWindowConfigurator.configure(window)

        #expect(window.toolbar == nil)
        #expect(window.toolbarStyle == .unified)
        #expect(window.titleVisibility == .visible)

        let swiftUIToolbar = NSToolbar(identifier: "SwiftUIOwnedSettingsToolbar")
        swiftUIToolbar.displayMode = .iconAndLabel
        window.toolbar = swiftUIToolbar

        MacSettingsWindowConfigurator.configure(window)

        #expect(window.toolbar === swiftUIToolbar)
        #expect(window.toolbar?.displayMode == .iconOnly)
    }
    #endif

    @MainActor
    @Test
    func macAccountSelectionRefreshesImageLimitOnlyWhenSignedIn() async {
        let fetchedCount = LockIsolated(0)
        let signedOutStore = TestStore(
            initialState: SettingReducer.State(usesMacWindowRouting: true),
            reducer: SettingReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.cookieClient = .testing()
            $0.imageLimitClient = .unimplemented
        }
        signedOutStore.exhaustivity = .off
        await signedOutStore.send(.selectMacScreen(.account))
        await signedOutStore.receive(\.macAccount.onPresented)
        await signedOutStore.receive(\.macAccount.loadCookies)
        await signedOutStore.skipInFlightEffects()
        #expect(signedOutStore.state.macAccount.imageLimit.loadState == .idle)

        let expectedStatus = ImageLimitStatus(
            mode: .accountBased(used: 100, limit: 5_000, resetOffer: nil),
            balances: ImageLimitBalances(galleryPoints: 5_000, credits: 1_000)
        )
        let signedInStore = TestStore(
            initialState: SettingReducer.State(usesMacWindowRouting: true),
            reducer: SettingReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.cookieClient = .testing(memberID: "member-1", passHash: "hash-1")
            $0.imageLimitClient.fetchStatus = { _ in
                fetchedCount.withValue({ $0 += 1 })
                return expectedStatus
            }
        }
        signedInStore.exhaustivity = .off
        await signedInStore.send(.selectMacScreen(.account))
        await signedInStore.receive(\.macAccount.onPresented)
        await signedInStore.receive(\.macAccount.imageLimit.fetchStatusDone.success)
        await signedInStore.skipInFlightEffects()
        #expect(fetchedCount.value == 1)
        #expect(signedInStore.state.macAccount.imageLimit.loadState == .loaded(expectedStatus))
    }

    @MainActor
    @Test
    func macStandaloneLoginRefreshesImageLimitAndLogoutResetsIt() async throws {
        let storage = InMemoryStorage()
        let cookieClient = CookieClient.testing()
        let fetchedCount = LockIsolated(0)
        let expectedStatus = ImageLimitStatus(
            mode: .accountBased(used: 4_200, limit: 5_000, resetOffer: nil),
            balances: ImageLimitBalances(galleryPoints: 15_000, credits: 2_000)
        )

        try await withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            var initialState = SettingReducer.State(usesMacWindowRouting: true)
            initialState.standaloneLogin = .init()

            let store = TestStore(initialState: initialState, reducer: SettingReducer.init) {
                $0.analyticsClient = .noop
                $0.cookieClient = cookieClient
                $0.defaultInMemoryStorage = storage
                $0.dfClient = .noop
                $0.ehSettingClient = .noop
                $0.hapticsClient = .noop
                $0.imageLimitClient.fetchStatus = { _ in
                    fetchedCount.withValue({ $0 += 1 })
                    return expectedStatus
                }
                $0.libraryClient = .noop
                $0.myTagsClient = .noop
            }
            store.exhaustivity = .off

            let loginResponse = try #require(
                HTTPURLResponse(
                    url: Defaults.URL.login,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: [
                        "Set-Cookie": [
                            "\(Defaults.Cookie.ipbMemberId)=12345; Path=/",
                            "\(Defaults.Cookie.ipbPassHash)=0123456789abcdef0123456789abcdef; Path=/"
                        ].joined(separator: ", ")
                    ]
                )
            )
            await store.send(.standaloneLogin(.presented(.loginDone(.success(loginResponse)))))
            await store.receive(\.macAccount.loadCookies)
            await store.receive(\.macAccount.imageLimit.fetchStatusDone.success)
            #expect(fetchedCount.value == 1)
            #expect(store.state.macAccount.imageLimit.loadState == .loaded(expectedStatus))

            await store.send(.macAccount(.onLogoutConfirmButtonTapped))
            await store.receive(\.macAccount.imageLimit.resetForSignedOut)
            await store.finish()
            #expect(store.state.macAccount.imageLimit.loadState == .idle)
        }
    }
}
