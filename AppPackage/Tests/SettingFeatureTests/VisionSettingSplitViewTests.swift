import AnalyticsClient
import ApplicationClient
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import DFClient
import EhSettingClient
import Foundation
import HapticsClient
import ImageLimitClient
import LibraryClient
import LogsClient
import MyTagsClient
@testable import SettingFeature
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct VisionSettingSplitViewTests {
    @MainActor
    @Test
    func pushLoginPresentsStandaloneSheetWithoutMutatingPathOrMacWindowRequest() async throws {
        let cookieClient = CookieClient.testing()
        let store = TestStore(
            initialState: SettingReducer.State(
                usesMacWindowRouting: false,
                usesSplitViewSettings: true,
                presentsLoginAsSheet: true
            ),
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

        await store.send(.pushLogin) {
            $0.standaloneLogin = .init()
        }
        #expect(store.state.path.isEmpty)
        #expect(store.state.macLoginWindowRequestID == 0)

        await store.send(.standaloneLogin(.dismiss)) {
            $0.standaloneLogin = nil
        }

        await store.send(.macAccount(.delegate(.pushLogin))) {
            $0.standaloneLogin = .init()
        }
        #expect(store.state.path.isEmpty)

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
        store.exhaustivity = .off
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
        await store.finish()
    }

    @MainActor
    @Test
    func selectMacScreenUpdatesActiveScreenAndClearsNestedPath() async {
        let storage = InMemoryStorage()

        await withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            var initialState = SettingReducer.State(
                usesMacWindowRouting: false,
                usesSplitViewSettings: true,
                presentsLoginAsSheet: true
            )
            initialState.path.append(.blockedUsers(.init()))

            let store = TestStore(initialState: initialState, reducer: SettingReducer.init) {
                $0.analyticsClient = .noop
                $0.codeContributorsClient.fetch = { [] }
                $0.cookieClient = .noop
                $0.defaultInMemoryStorage = storage
                $0.libraryClient = .noop
            }
            store.exhaustivity = .off

            await store.send(.selectMacScreen(.general)) {
                $0.selectedMacScreen = .general
                $0.path.removeAll()
            }
            await store.receive(\.macGeneral.calculateWebImageDiskCache)

            await store.send(.selectMacScreen(.account)) {
                $0.selectedMacScreen = .account
                $0.path.removeAll()
            }
            await store.receive(\.macAccount.onPresented)
            await store.finish()
        }
    }

    @MainActor
    @Test
    func loadUserSettingsDoneInitializesSelectedSplitScreenWhenSplitViewEnabled() async {
        let store = TestStore(
            initialState: SettingReducer.State(
                usesMacWindowRouting: false,
                usesSplitViewSettings: true,
                presentsLoginAsSheet: true
            ),
            reducer: SettingReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
        }
        store.exhaustivity = .off

        await store.send(.loadUserSettingsDone) {
            $0.hasLoadedInitialSetting = true
        }
        await store.receive(\.macAccount.onPresented)
        await store.finish()
    }

    #if os(visionOS)
    @MainActor
    @Test
    func visionOSDefaultsToSplitViewModalLoginAndSkipsAppIconSync() async {
        let state = SettingReducer.State()
        #expect(!state.usesMacWindowRouting)
        #expect(state.usesSplitViewSettings)
        #expect(state.presentsLoginAsSheet)

        let store = TestStore(initialState: state, reducer: SettingReducer.init) {
            $0.analyticsClient = .noop
        }

        await store.send(.syncAppIconType)
        await store.finish()
    }
    #endif
}
