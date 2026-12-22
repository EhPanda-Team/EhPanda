@testable import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import Foundation
import Sharing
import Testing
import TestingSupport

// The analytics level decides what leaves the app (D-06a, D-06b, D-06f, DD-09a), proven against a
// recording `TelemetrySDK` and a recording install-signal trigger, with a non-nil test app ID. The
// install signal's two paths (Minimal by hand, Basic and Full through the SDK) are in
// `InstallSignalPathTests`. The
// signals are the rendering suite's fixtures, so a case added to `AnalyticsSignal` needs a fixture
// (its count is pinned there), a `minimumLevel` (the switch is exhaustive) and an entry in
// `basicCases` or `fullOnlyCases` below, or this suite fails.
//
// Each case's `@Shared(.setting)` lives in the case's own suite from `.isolatedAppStorage`, so the cases run
// in parallel; a "relaunch" is a new client over the same suite and the same recorders.
@Suite(.isolatedAppStorage)
struct AnalyticsLevelGateTests {
    /// Screens and features, and kinds of errors (D-06f), and the 3.0 flows (20-12, signed off): the
    /// first-launch screens, the analytics choice and comment moderation, all under "which screens and
    /// features you use".
    private static let basicCases: Set<String> = [
        "tabOpened", "homeSectionViewed", "filterPanelOpened", "quickSearchPanelOpened", "savedSearchUsed",
        "tagTapped", "searchPerformed", "errorSurfaced", "loginFailed", "cloudflareChallengeEncountered",
        "firstLaunchCompleted", "analyticsLevelChanged", "commentReportOutcome", "commentPosterBlocked",
        "commentPosterUnblocked", "blockedCommentShown", "commentPostingWarningAnswered"
    ]
    /// Reading and download activity (D-06f).
    private static let fullOnlyCases: Set<String> = [
        "galleryDetailOpened", "readingSessionEnded", "downloadStateChanged"
    ]
    /// The one default parameter at Basic: where the app came from (20-12 §3, owner decision).
    private static let basicDefaultParameterKeys: Set<String> = ["App.distributionChannel"]
    private static let defaultParameterKeys: Set<String> = [
        "App.host", "App.loggedIn", "App.readingDirection", "App.dualPageMode", "App.translateTags",
        "App.distributionChannel"
    ]

    // MARK: Before the choice

    @Test
    func noLevelMakesNoSDKCallAndNoInstallSignal() {
        let harness = GateHarness(level: nil)

        harness.apply(nil)
        harness.sendEveryFixture()

        #expect(harness.sdk.calls.value.isEmpty)
        #expect(harness.installSignals.value == 0)
        // Nothing claimed the install signal either: it is still to be sent at the first choice.
        #expect(harness.installState == InstallSignalState())
    }

    @Test(arguments: [nil, .minimal, .basic, .full] as [AnalyticsLevel?])
    func aSignalSentBeforeAnyApplyIsDropped(level: AnalyticsLevel?) {
        let harness = GateHarness(level: level)

        harness.sendEveryFixture()

        #expect(harness.sdk.calls.value.isEmpty)
        #expect(harness.installSignals.value == 0)
    }

    // MARK: Minimal

    @Test
    func minimalSendsTheInstallSignalByHandAndNeverInitialisesTheSDK() {
        let harness = GateHarness(level: .minimal)

        harness.apply(.minimal)
        harness.sendEveryFixture()
        harness.apply(.minimal)
        harness.sendEveryFixture()

        #expect(harness.installSignals.value == 2)
        #expect(harness.sdk.calls.value.isEmpty)
    }

    @Test
    func minimalNeverInitialisesTheSDKAcrossARelaunch() {
        let harness = GateHarness(level: .minimal)
        harness.apply(.minimal)
        harness.sendEveryFixture()

        let relaunched = harness.relaunched()
        relaunched.apply(.minimal)
        relaunched.sendEveryFixture()

        #expect(harness.sdk.initializeCount == 0)
        #expect(harness.sdk.calls.value.isEmpty)
        // Each apply asks the sender; the sender itself sends once per install
        // (`InstallSignalSenderTests`).
        #expect(harness.installSignals.value == 2)
    }

    // MARK: Basic

    @Test
    func basicInitialisesTheSDKOnceAndSendsTheInstallSignalThroughIt() {
        let harness = GateHarness(level: .basic)

        harness.apply(.basic)
        harness.apply(.basic)

        #expect(harness.sdk.initializeCount == 1)
        #expect(harness.sdk.calls.value.first == GateHarness.initialized)
        #expect(harness.sdk.installSignalCount == 1)
        #expect(harness.installSignals.value == 0)
    }

    @Test
    func basicSendsExactlyTheScreenFeatureAndErrorSignalsWithOnlyTheChannelAsADefaultParameter() {
        let harness = GateHarness(level: .basic)
        harness.apply(.basic)

        let sent = harness.sendEachFixtureRecordingWhatReachedTheSDK()

        #expect(Set(sent.keys) == Self.basicCases)
        for (name, defaultParameters) in sent {
            #expect(
                Set(defaultParameters.keys) == Self.basicDefaultParameterKeys,
                "\(name) carried \(defaultParameters.keys.sorted())"
            )
        }
    }

    // MARK: Full

    @Test
    func fullSendsEverySignalWithTheFiveSettingsParametersAndTheChannel() {
        let harness = GateHarness(level: .full)
        harness.apply(.full)

        let sent = harness.sendEachFixtureRecordingWhatReachedTheSDK()

        #expect(Set(sent.keys) == Self.basicCases.union(Self.fullOnlyCases))
        #expect(sent.count == 20)
        for (name, defaultParameters) in sent {
            #expect(Set(defaultParameters.keys) == Self.defaultParameterKeys, "\(name)")
        }
        #expect(harness.sdk.initializeCount == 1)
    }

    // MARK: Level changes

    @Test
    func loweringToMinimalTerminatesTheSDKAndDropsEverySignal() {
        let harness = GateHarness(level: .full)
        harness.apply(.full)

        harness.setLevel(.minimal)
        harness.apply(.minimal)
        let before = harness.sdk.calls.value.count
        harness.sendEveryFixture()
        harness.apply(.minimal)

        #expect(harness.sdk.terminateCount == 1)
        #expect(harness.sdk.calls.value.dropFirst(before).isEmpty)
        // The install signal went out with the first start, through the SDK, before the SDK stopped.
        #expect(harness.sdk.calls.value.map(\.kind) == [.initialize, .signal, .terminate])
    }

    @Test
    func raisingFromMinimalInitialisesTheSDKAgain() {
        let harness = GateHarness(level: .full)
        harness.apply(.full)
        harness.setLevel(.minimal)
        harness.apply(.minimal)

        harness.setLevel(.basic)
        harness.apply(.basic)

        #expect(harness.sdk.initializeCount == 2)
        #expect(harness.sdk.terminateCount == 1)
        // The install signal was sent once, at the first start; the second start does not repeat it.
        #expect(harness.sdk.calls.value.map(\.kind) == [.initialize, .signal, .terminate, .initialize])
        #expect(harness.sdk.installSignalCount == 1)
        // Only the Minimal apply asks the hand-built sender, which finds the install already settled.
        #expect(harness.installSignals.value == 1)
    }

    @Test
    func loweringFromFullToBasicKeepsTheSDKAndDropsTheFullOnlySignals() {
        let harness = GateHarness(level: .full)
        harness.apply(.full)

        harness.setLevel(.basic)
        harness.apply(.basic)
        let sent = harness.sendEachFixtureRecordingWhatReachedTheSDK()

        #expect(harness.sdk.initializeCount == 1)
        #expect(harness.sdk.terminateCount == 0)
        #expect(Set(sent.keys) == Self.basicCases)
    }

    // A level stored lower than the running SDK, before `apply` catches up, already drops signals:
    // `send` reads the stored level live.
    @Test
    func theStoredLevelGatesSignalsBeforeApplyCatchesUp() {
        let harness = GateHarness(level: .full)
        harness.apply(.full)
        harness.sdk.calls.setValue([])

        harness.setLevel(.minimal)
        harness.sendEveryFixture()
        harness.setLevel(nil)
        harness.sendEveryFixture()

        #expect(harness.sdk.calls.value.isEmpty)
    }

    // MARK: Classification

    @Test(arguments: AnalyticsSignalRenderingTests.fixtures)
    func everySignalHasTheLevelItsDescriptionPromises(fixture: SignalRenderingFixture) {
        let name = GateHarness.caseName(of: fixture.signal)
        let expected: AnalyticsLevel? = if Self.basicCases.contains(name) {
            .basic
        } else if Self.fullOnlyCases.contains(name) {
            .full
        } else {
            nil
        }

        #expect(expected != nil, "\(name) has no expected level in this suite")
        #expect(fixture.signal.minimumLevel == expected)
        #expect(!fixture.signal.isSent(at: nil))
        #expect(!fixture.signal.isSent(at: .minimal))
        #expect(fixture.signal.isSent(at: .basic) == (expected == .basic))
        #expect(fixture.signal.isSent(at: .full))
    }

    @Test
    func theClassificationCoversEveryCaseOnce() {
        let names = AnalyticsSignalRenderingTests.fixtures.map({ GateHarness.caseName(of: $0.signal) })

        #expect(Set(names).count == 20)
        #expect(Self.basicCases.isDisjoint(with: Self.fullOnlyCases))
        #expect(Set(names) == Self.basicCases.union(Self.fullOnlyCases))
    }
}

// MARK: Recorders

/// One SDK call, as the recording fake saw it.
enum SDKCall: Equatable, Sendable {
    case initialize(appID: String, namespace: String, salt: String?)
    case terminate
    case signal(name: String, parameters: [String: String], defaultParameters: [String: String])
    case errorOccurred(id: String, defaultParameters: [String: String])

    enum Kind: Equatable {
        case initialize
        case terminate
        case signal
    }

    var kind: Kind {
        switch self {
        case .initialize:
            .initialize

        case .terminate:
            .terminate

        case .signal, .errorOccurred:
            .signal
        }
    }
}

/// Records every call, and evaluates the configured default parameters at each signal, as the SDK
/// does.
final class RecordingSDK: Sendable {
    let calls = LockIsolated<[SDKCall]>([])
    private let configuration = LockIsolated<TelemetrySDK.Configuration?>(nil)

    var initializeCount: Int {
        calls.value.filter({ $0.kind == .initialize }).count
    }

    var terminateCount: Int {
        calls.value.filter({ $0.kind == .terminate }).count
    }

    /// The `App.installed` signals the SDK was handed.
    var installSignalCount: Int {
        calls.value.filter({
            if case .signal(InstallSignalSender.signalType, _, _) = $0 { true } else { false }
        }).count
    }

    var sdk: TelemetrySDK {
        TelemetrySDK(
            initialize: { [calls, configuration] config in
                configuration.setValue(config)
                calls.withValue({
                    $0.append(.initialize(appID: config.appID, namespace: config.namespace, salt: config.salt))
                })
            },
            terminate: { [calls, configuration] in
                configuration.setValue(nil)
                calls.withValue({ $0.append(.terminate) })
            },
            signal: { [calls, configuration] name, parameters in
                let defaultParameters = configuration.value?.defaultParameters() ?? [:]
                calls.withValue({
                    $0.append(.signal(name: name, parameters: parameters, defaultParameters: defaultParameters))
                })
            },
            errorOccurred: { [calls, configuration] id, _, _ in
                let defaultParameters = configuration.value?.defaultParameters() ?? [:]
                calls.withValue({ $0.append(.errorOccurred(id: id, defaultParameters: defaultParameters)) })
            }
        )
    }
}

/// A live-gated client over a recording SDK and an install trigger whose hand-built path is a counter and
/// whose SDK claim is the real one, over the case's own storage.
struct GateHarness {
    static let appID = "TEST-APP-ID"
    static let namespace = "TEST-NAMESPACE"
    static let salt = "test-salt"
    static let channel = DistributionChannel.altstore
    static let initialized = SDKCall.initialize(appID: appID, namespace: namespace, salt: salt)

    let sdk: RecordingSDK
    let installSignals: LockIsolated<Int>
    let client: AnalyticsClient

    init(
        level: AnalyticsLevel?,
        sdk: RecordingSDK = RecordingSDK(),
        installSignals: LockIsolated<Int> = LockIsolated(0)
    ) {
        self.sdk = sdk
        self.installSignals = installSignals
        client = AnalyticsClient.live(
            appID: Self.appID,
            namespace: Self.namespace,
            salt: Self.salt,
            sdk: sdk.sdk,
            installSignal: InstallSignalTrigger(
                ensureSent: { installSignals.withValue({ $0 += 1 }) },
                claimForSDK: { InstallSignalSender.claimForSDK() }
            ),
            distributionChannel: { Self.channel }
        )
        setLevel(level)
    }

    /// A new client over the same storage and recorders, as after a relaunch.
    func relaunched() -> Self {
        @Shared(.setting) var setting
        return Self(level: setting.analyticsLevel, sdk: sdk, installSignals: installSignals)
    }

    /// The persisted install-signal record, which both paths settle.
    var installState: InstallSignalState {
        @Shared(.installSignal) var state
        return state
    }

    func setLevel(_ level: AnalyticsLevel?) {
        @Shared(.setting) var setting
        $setting.withLock {
            $0.analyticsLevel = level
            $0.galleryHost = .ehentai
        }
    }

    /// Applies `level`. The recording SDK evaluates the default parameters at the install signal, which
    /// `apply` sends at Basic and Full, and the Full ones read the login state: it needs the same cookie
    /// client the fixtures' sends are given.
    func apply(_ level: AnalyticsLevel?) {
        withDependencies {
            $0.cookieClient = .testing()
        } operation: {
            client.apply(level)
        }
    }

    func sendEveryFixture() {
        withDependencies {
            $0.cookieClient = .testing()
        } operation: {
            for fixture in AnalyticsSignalRenderingTests.fixtures {
                client.send(fixture.signal)
            }
        }
    }

    /// Sends each fixture alone and returns, by case name, the default parameters of each one that
    /// reached the SDK.
    func sendEachFixtureRecordingWhatReachedTheSDK() -> [String: [String: String]] {
        var reached: [String: [String: String]] = [:]
        withDependencies {
            $0.cookieClient = .testing()
        } operation: {
            for fixture in AnalyticsSignalRenderingTests.fixtures {
                let before = sdk.calls.value.count
                client.send(fixture.signal)
                for call in sdk.calls.value.dropFirst(before) {
                    switch call {
                    case .signal(_, _, let defaultParameters), .errorOccurred(_, let defaultParameters):
                        reached[Self.caseName(of: fixture.signal)] = defaultParameters

                    case .initialize, .terminate:
                        break
                    }
                }
            }
        }
        return reached
    }

    /// The case's name, without its associated values.
    static func caseName(of signal: AnalyticsSignal) -> String {
        let description = String(describing: signal)
        return String(description.prefix(while: { $0 != "(" }))
    }
}
