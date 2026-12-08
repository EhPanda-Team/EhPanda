@testable import AnalyticsClient
import AppModels
import ComposableArchitecture
import Foundation
import Sharing
import Testing
import TestingSupport

// The install signal has two paths, and the level picks one: Minimal posts it by hand under a random user
// (`InstallSignalSenderTests` pins that request), Basic and Full hand it to the SDK, right after the SDK
// starts, so it counts under the SDK's own user and carries the SDK's default parameters, the system
// version included. The record of the install (`InstallSignalState`) is shared, so one install is sent
// once, by whichever path runs first. The harness's hand-built path is a counter and its SDK claim is the
// real one, over the case's own storage.
@Suite(.isolatedAppStorage)
struct InstallSignalPathTests {
    // The explicit parameter is the channel the client was given; the default parameter is the SDK's own
    // channel read, which the harness leaves at the test run's (`source`), so the two differ here and a
    // mix-up between them would show.
    private static let installed = SDKCall.signal(
        name: "App.installed",
        parameters: ["App.distributionChannel": GateHarness.channel.rawValue],
        defaultParameters: ["App.distributionChannel": DistributionChannel.current.rawValue]
    )

    // MARK: Basic and Full go through the SDK

    @Test
    func basicSendsTheInstallSignalThroughTheSDKRightAfterItStarts() {
        let harness = GateHarness(level: .basic)

        harness.apply(.basic)

        #expect(harness.sdk.calls.value == [
            .initialize(appID: GateHarness.appID, salt: GateHarness.salt),
            Self.installed
        ])
        // Not by hand: the SDK's user is the one it counts under.
        #expect(harness.installSignals.value == 0)
        #expect(harness.installState == InstallSignalState(settled: true, clientUser: nil))
    }

    @Test
    func fullSendsItThroughTheSDKWithTheDefaultParametersEverySDKSignalCarries() {
        let harness = GateHarness(level: .full)

        harness.apply(.full)

        #expect(harness.sdk.calls.value.map(\.kind) == [.initialize, .signal])
        guard case let .signal(name, parameters, defaultParameters)? = harness.sdk.calls.value.last else {
            Issue.record("The install signal did not reach the SDK")
            return
        }
        #expect(name == "App.installed")
        #expect(parameters == ["App.distributionChannel": GateHarness.channel.rawValue])
        // The SDK evaluates these on every signal, so the install signal has them too.
        #expect(Set(defaultParameters.keys) == [
            "App.host", "App.loggedIn", "App.readingDirection", "App.dualPageMode", "App.translateTags",
            "App.distributionChannel"
        ])
        #expect(harness.installSignals.value == 0)
    }

    @Test(arguments: [.basic, .full] as [AnalyticsLevel])
    func theInstallSignalIsTheFirstSignalOfTheLaunch(level: AnalyticsLevel) {
        let harness = GateHarness(level: level)

        harness.apply(level)
        harness.sendEveryFixture()

        let calls = harness.sdk.calls.value
        #expect(calls.first?.kind == .initialize)
        guard case let .signal(name, _, _)? = calls.dropFirst().first else {
            Issue.record("The second SDK call was not a signal")
            return
        }
        #expect(name == "App.installed")
        #expect(harness.sdk.installSignalCount == 1)
    }

    @Test(arguments: [.basic, .full] as [AnalyticsLevel])
    func theInstallSignalIsSentOncePerInstallAcrossAppliesAndRelaunches(level: AnalyticsLevel) {
        let harness = GateHarness(level: level)

        harness.apply(level)
        harness.apply(level)
        let relaunched = harness.relaunched()
        relaunched.apply(level)
        relaunched.apply(level)

        #expect(harness.sdk.installSignalCount == 1)
        #expect(harness.sdk.initializeCount == 2)
        #expect(harness.installSignals.value == 0)
    }

    // MARK: Minimal posts it by hand

    @Test
    func minimalNeverHandsTheInstallSignalToTheSDKAndLeavesTheInstallToTheSender() {
        let harness = GateHarness(level: .minimal)

        harness.apply(.minimal)
        harness.apply(.minimal)

        #expect(harness.installSignals.value == 2)
        #expect(harness.sdk.calls.value.isEmpty)
        // The SDK path did not claim it: the hand-built sender settles it when the server answers.
        #expect(harness.installState == InstallSignalState())
    }

    // MARK: Level changes

    @Test
    func raisingFromMinimalBeforeTheHandBuiltPostSettledSendsItThroughTheSDKInstead() {
        let harness = GateHarness(level: .minimal)
        harness.apply(.minimal)

        harness.setLevel(.basic)
        harness.apply(.basic)

        #expect(harness.installSignals.value == 1)
        #expect(harness.sdk.installSignalCount == 1)
        #expect(harness.installState == InstallSignalState(settled: true, clientUser: nil))
    }

    @Test
    func raisingFromMinimalAfterTheHandBuiltPostSettledSendsNothingMore() {
        let harness = GateHarness(level: .minimal)
        harness.apply(.minimal)
        // The hand-built sender's own settle, as `InstallSignalSenderTests` proves it.
        @Shared(.installSignal) var state
        $state.withLock({ $0 = InstallSignalState(settled: true, clientUser: nil) })

        harness.setLevel(.full)
        harness.apply(.full)

        #expect(harness.sdk.installSignalCount == 0)
        #expect(harness.sdk.calls.value.map(\.kind) == [.initialize])
    }

    @Test
    func aLevelChosenAfterAnUnchosenLaunchSendsTheInstallSignalAtTheChoice() {
        let harness = GateHarness(level: nil)
        harness.apply(nil)
        #expect(harness.sdk.calls.value.isEmpty)

        harness.setLevel(.basic)
        harness.apply(.basic)

        #expect(harness.sdk.calls.value.map(\.kind) == [.initialize, .signal])
        #expect(harness.sdk.installSignalCount == 1)
    }

    @Test
    func loweringToMinimalAfterTheSDKSentItNeverSendsItAgainByHand() {
        let harness = GateHarness(level: .full)
        harness.apply(.full)

        harness.setLevel(.minimal)
        harness.apply(.minimal)

        #expect(harness.sdk.installSignalCount == 1)
        // The sender is asked, and finds the install settled (`InstallSignalSenderTests`).
        #expect(harness.installState.settled)
    }
}
