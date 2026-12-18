import AnalyticsClient
import AppLaunchAutomationClient
import AppModels
import AppTools
import ComposableArchitecture
import DownloadClient
import Foundation
import HapticsClient
@testable import ReadingFeature
import Sharing
import Synchronization
import Testing
import TestingSupport
import VolumeButtonClient

private final class VolumeButtonProbe: Sendable {
    struct Counters: Sendable {
        var subscribeCount = 0
        var cancelCount = 0
        var continuation: AsyncStream<VolumeButtonEvent>.Continuation?
    }

    private let state = Mutex(Counters())

    var subscribeCount: Int {
        state.withLock({ $0.subscribeCount })
    }

    var cancelCount: Int {
        state.withLock({ $0.cancelCount })
    }

    func makeClient(isAvailable: Bool = true) -> VolumeButtonClient {
        VolumeButtonClient(
            isAvailable: { isAvailable },
            events: { [self] in
                let (stream, continuation) = AsyncStream.makeStream(of: VolumeButtonEvent.self)
                state.withLock {
                    $0.subscribeCount += 1
                    $0.continuation = continuation
                }
                continuation.onTermination = { [self] _ in
                    self.state.withLock {
                        $0.cancelCount += 1
                        $0.continuation = nil
                    }
                }
                return stream
            }
        )
    }
}

@Suite(.isolatedAppStorage)
struct VolumeButtonPagingTests {

    @MainActor
    private static func makeStore(
        setting: Setting,
        pageCount: Int = 10,
        startPage: Int = 1,
        isLandscape: Bool = false,
        isWebtoon: Bool? = nil,
        showsPanel: Bool = false,
        client: VolumeButtonClient
    ) -> TestStoreOf<ReadingReducer> {
        let inMemoryStorage = InMemoryStorage()
        let store = withDependencies {
            $0.defaultInMemoryStorage = inMemoryStorage
            $0.volumeButtonClient = client
        } operation: {
            @Shared(.setting) var sharedSetting
            $sharedSetting.withLock({ $0 = setting })
            var gallery = Gallery.preview
            gallery.pageCount = pageCount
            var state = ReadingReducer.State(gallery: gallery)
            state.layoutIsLandscape = isLandscape
            state.isWebtoon = isWebtoon
            state.showsPanel = showsPanel
            if startPage > 1 {
                _ = state.position.turn(to: startPage, pageCount: pageCount)
                _ = state.position.pagerSettled(shown: startPage, generation: state.position.generation)
            }
            return TestStore(
                initialState: state,
                reducer: ReadingReducer.init,
                withDependencies: {
                    $0.analyticsClient = .noop
                    $0.appLaunchAutomationClient = .none
                    $0.continuousClock = ImmediateClock()
                    $0.date = .constant(Date(timeIntervalSince1970: 1_700_000_000))
                    $0.defaultInMemoryStorage = inMemoryStorage
                    $0.downloadClient = .init()
                    $0.hapticsClient = .noop
                    $0.volumeButtonClient = client
                }
            )
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        return store
    }

    @MainActor
    @Test
    func defaultOffDoesNotSubscribeOnPresent() async {
        let probe = VolumeButtonProbe()
        let store = Self.makeStore(
            setting: Setting(turnsPagesWithVolumeButtons: false),
            client: probe.makeClient()
        )

        await store.send(.onPresented)
        await Task.yield()
        #expect(probe.subscribeCount == 0)
        #expect(store.state.shouldObserveVolumeButtons == false)

        await store.send(.onPerformDismiss)
        await store.skipInFlightEffects(strict: false)
    }

    @MainActor
    @Test(arguments: [
        ReadingDirection.leftToRight,
        ReadingDirection.rightToLeft,
        ReadingDirection.vertical
    ])
    func volumeDownAdvancesAndVolumeUpGoesBackInEveryDirection(direction: ReadingDirection) async {
        let probe = VolumeButtonProbe()
        let setting = Setting(readingDirection: direction, turnsPagesWithVolumeButtons: true)
        let store = Self.makeStore(setting: setting, startPage: 3, client: probe.makeClient())

        await store.send(.onPresented)
        await Task.yield()
        #expect(probe.subscribeCount == 1)

        await store.send(.onVolumeButtonPressed(.volumeDown)) {
            $0.manualTurnCount = 1
        }
        await store.receive(\.turn, 4)

        await store.send(.onVolumeButtonPressed(.volumeUp)) {
            $0.manualTurnCount = 2
        }
        await store.receive(\.turn, 3)

        await store.send(.onPerformDismiss)
        await store.skipInFlightEffects(strict: false)
    }

    @MainActor
    @Test
    func dualPageLandscapeStepsBySpreadAndRespectsBoundaries() async {
        let probe = VolumeButtonProbe()
        let setting = Setting(
            readingDirection: .rightToLeft,
            turnsPagesWithVolumeButtons: true,
            enableDualPageMode: true,
            exceptCover: true
        )
        let store = Self.makeStore(
            setting: setting,
            pageCount: 5,
            startPage: 1,
            isLandscape: true,
            client: probe.makeClient()
        )

        await store.send(.onPresented)
        await Task.yield()

        // First page boundary: volume up is a silent no-op while still incrementing manualTurnCount.
        await store.send(.onVolumeButtonPressed(.volumeUp)) {
            $0.manualTurnCount = 1
        }
        #expect(store.state.position.displayedPage == 1)

        // Cover (1) -> first spread (2) -> next spread (4) -> final page (5).
        await store.send(.onVolumeButtonPressed(.volumeDown)) {
            $0.manualTurnCount = 2
        }
        await store.receive(\.turn, 2)

        await store.send(.onVolumeButtonPressed(.volumeDown)) {
            $0.manualTurnCount = 3
        }
        await store.receive(\.turn, 5)

        // Final boundary: volume down is a silent no-op.
        await store.send(.onVolumeButtonPressed(.volumeDown)) {
            $0.manualTurnCount = 4
        }
        #expect(store.state.position.displayedPage == 5)

        await store.send(.onPerformDismiss)
        await store.skipInFlightEffects(strict: false)
    }

    @MainActor
    @Test(arguments: [false, true])
    func volumeTurnsLeaveShowsPanelUnchanged(initialShowsPanel: Bool) async {
        let probe = VolumeButtonProbe()
        let setting = Setting(readingDirection: .leftToRight, turnsPagesWithVolumeButtons: true)
        let store = Self.makeStore(
            setting: setting,
            startPage: 2,
            showsPanel: initialShowsPanel,
            client: probe.makeClient()
        )

        await store.send(.onPresented)
        await store.send(.onVolumeButtonPressed(.volumeDown))
        await store.receive(\.turn, 3)
        #expect(store.state.showsPanel == initialShowsPanel)

        await store.send(.onVolumeButtonPressed(.volumeUp))
        await store.receive(\.turn, 2)
        #expect(store.state.showsPanel == initialShowsPanel)

        await store.send(.onPerformDismiss)
        await store.skipInFlightEffects(strict: false)
    }

    @MainActor
    @Test
    func sheetsScrubScenePhaseSettingToggleAndDismissGateObservation() async {
        let probe = VolumeButtonProbe()
        let setting = Setting(readingDirection: .leftToRight, turnsPagesWithVolumeButtons: true)
        let store = Self.makeStore(setting: setting, startPage: 2, client: probe.makeClient())

        await store.send(.onPresented)
        await Task.yield()
        #expect(probe.subscribeCount == 1)
        #expect(probe.cancelCount == 0)

        // Reading Settings sheet cancels observation; dismiss re-subscribes.
        await store.send(.presentReadingSetting)
        await Task.yield()
        #expect(probe.cancelCount == 1)
        await store.send(.destination(.dismiss))
        await Task.yield()
        #expect(probe.subscribeCount == 2)

        // Share sheet cancels observation; dismiss re-subscribes.
        await store.send(.presentShare(.init(value: .data(Data()))))
        await Task.yield()
        #expect(probe.cancelCount == 2)
        await store.send(.destination(.dismiss))
        await Task.yield()
        #expect(probe.subscribeCount == 3)

        // Slider scrub cancels observation; release re-subscribes.
        await store.send(.binding(.set(\.showsSliderPreview, true)))
        await store.send(.binding(.set(\.sliderValue, 5)))
        await Task.yield()
        #expect(probe.cancelCount == 3)
        await store.send(.binding(.set(\.showsSliderPreview, false)))
        await Task.yield()
        #expect(probe.subscribeCount == 4)

        // Inactive/background scene phase cancels; active re-subscribes.
        await store.send(.onScenePhaseChanged(false))
        await Task.yield()
        #expect(probe.cancelCount == 4)
        await store.send(.onScenePhaseChanged(true))
        await Task.yield()
        #expect(probe.subscribeCount == 5)

        // Toggling off inside Reading Settings keeps stream unsubscribed after dismiss.
        await store.send(.presentReadingSetting)
        await Task.yield()
        #expect(probe.cancelCount == 5)
        store.state.$setting.withLock({ $0.turnsPagesWithVolumeButtons = false })
        await store.send(.destination(.dismiss))
        await Task.yield()
        #expect(probe.subscribeCount == 5)

        // Toggling back on via direct refresh subscribes again.
        store.state.$setting.withLock({ $0.turnsPagesWithVolumeButtons = true })
        await store.send(.refreshVolumeButtonObservation)
        await Task.yield()
        #expect(probe.subscribeCount == 6)

        // Dismiss cancels immediately.
        await store.send(.onPerformDismiss)
        await Task.yield()
        #expect(probe.cancelCount == 6)
        await store.skipInFlightEffects(strict: false)
    }

    @MainActor
    @Test
    func unavailableClientNoOpsCleanly() async {
        let setting = Setting(turnsPagesWithVolumeButtons: true)
        let store = Self.makeStore(setting: setting, client: .noop)

        await store.send(.onPresented)
        await Task.yield()
        await store.send(.onPerformDismiss)
        await store.skipInFlightEffects(strict: false)
    }
}
