import AnalyticsClient
import ComposableArchitecture
import LibraryClient
@testable import SettingFeature
import Testing
import TestingSupport
import UpdaterClient

@Suite(.isolatedAppStorage)
struct GeneralSettingTests {
    @MainActor
    @Test(arguments: [false, true])
    func refreshAutomaticUpdatesHydratesStateFromUpdaterClient(expected: Bool) async {
        var updaterClient = UpdaterClient.noop
        updaterClient.automaticallyChecksForUpdates = { expected }

        var initialState = GeneralSettingReducer.State()
        initialState.automaticallyChecksForUpdates = !expected

        let store = TestStore(initialState: initialState, reducer: GeneralSettingReducer.init) {
            $0.analyticsClient = .noop
            $0.updaterClient = updaterClient
        }

        await store.send(.refreshAutomaticUpdates)
        await store.receive(\.automaticUpdatesLoaded, expected) {
            $0.automaticallyChecksForUpdates = expected
        }
    }

    @MainActor
    @Test
    func togglingAutomaticUpdatesPersistsThroughUpdaterClient() async {
        let recordedValues = LockIsolated<[Bool]>([])
        var updaterClient = UpdaterClient.noop
        updaterClient.setAutomaticallyChecksForUpdates = { enabled in
            recordedValues.withValue({ $0.append(enabled) })
        }

        var initialState = GeneralSettingReducer.State()
        initialState.automaticallyChecksForUpdates = !expected

        let store = TestStore(initialState: initialState, reducer: GeneralSettingReducer.init) {
            $0.analyticsClient = .noop
            $0.updaterClient = updaterClient
        }

        await store.send(.automaticallyChecksForUpdatesChanged(true)) {
            $0.automaticallyChecksForUpdates = true
        }
        await store.send(.automaticallyChecksForUpdatesChanged(false)) {
            $0.automaticallyChecksForUpdates = false
        }
        await store.finish()

        #expect(recordedValues.value == [true, false])
    }

    @MainActor
    @Test
    func selectingMacGeneralScreenRefreshesAutomaticUpdatesState() async {
        var updaterClient = UpdaterClient.noop
        updaterClient.automaticallyChecksForUpdates = { true }

        let store = TestStore(
            initialState: SettingReducer.State(usesMacWindowRouting: true),
            reducer: SettingReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.libraryClient = .noop
            $0.updaterClient = updaterClient
        }
        store.exhaustivity = .off

        await store.send(.selectMacScreen(.general)) {
            $0.selectedMacScreen = .general
        }
        await store.receive(\.macGeneral.refreshAutomaticUpdates)
        await store.receive(\.macGeneral.automaticUpdatesLoaded, true) {
            $0.macGeneral.automaticallyChecksForUpdates = true
        }
        await store.finish()
    }
}
