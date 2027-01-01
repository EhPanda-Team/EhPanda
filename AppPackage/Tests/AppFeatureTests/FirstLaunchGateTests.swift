import AnalyticsClient
@testable import AppComponents
@testable import AppFeature
import AppLaunchAutomationClient
import ApplicationClient
import AppModels
import ComposableArchitecture
import CookieClient
import DFClient
import DownloadClient
import Foundation
import HapticsClient
import HomeFeature
import LibraryClient
import LogsClient
import SettingFeature
import Sharing
import SwiftUI
import Testing
import TestingSupport
import UserDefaultsClient

// The first-launch gate (D-03, D-04, DD-06, DD-07): until the current age declaration is confirmed the
// app does only local work, and the network-opening launch work runs once, at the unlock.
//
// @MainActor sits on members, never on this type: TCA's `TestStore.init` and `.state` are
// main-actor-isolated, so every store-driving case needs it (see 11-22-SUMMARY.md).
@Suite(.isolatedAppStorage)
struct FirstLaunchGateTests {
    // MARK: Locked launch

    // The download and analytics clients are left unimplemented: any call, including the first
    // download-client access that would build the live client and resume queued transfers, reports
    // an issue. The store is exhaustive, so a settings load would fail as an unexpected action.
    @MainActor
    @Test
    func aLockedLaunchRunsOnlyLocalWork() async {
        let store = Self.makeAppStore(ageDeclarationVersion: nil, dependencies: {
            $0.analyticsClient = .unimplemented
            $0.downloadClient = DownloadClient()
        })

        await store.send(.appDelegate(.onLaunchFinish))
        await store.receive(\.appLogsPump.startPump) {
            $0.appLogsPumpState.isPumpRunning = true
        }
        await store.receive(\.launchPreparationFinished) {
            $0.didFinishLaunchPreparation = true
        }
        await store.send(.onScenePhaseChange(.inactive)) {
            $0.scenePhase = .inactive
        }
        await store.send(.onScenePhaseChange(.active)) {
            $0.scenePhase = .active
            $0.recordedScenePhase = .active
        }
        await store.send(.appLogsPump(.pausePump)) {
            $0.appLogsPumpState.isPumpRunning = false
        }
        await store.finish()
    }

    @MainActor
    @Test
    func aLockedBackgroundTransitionIsRecordedNotReported() async {
        let store = Self.makeAppStore(ageDeclarationVersion: nil, dependencies: {
            $0.analyticsClient = .unimplemented
            $0.downloadClient = DownloadClient()
        })

        await store.send(.onScenePhaseChange(.background)) {
            $0.scenePhase = .background
            $0.hasEnteredBackground = true
            $0.recordedScenePhase = .background
        }
        await store.finish()
    }

    // A wording version other than the current one is not a confirmation (P-10).
    @MainActor
    @Test(arguments: [0, 2])
    func aStaleDeclarationVersionKeepsTheLaunchLocked(version: Int) async {
        let store = Self.makeAppStore(ageDeclarationVersion: version, dependencies: {
            $0.analyticsClient = .unimplemented
            $0.downloadClient = DownloadClient()
        })

        #expect(!store.state.isUnlocked)
        await store.send(.appDelegate(.onLaunchFinish))
        await store.receive(\.appLogsPump.startPump) {
            $0.appLogsPumpState.isPumpRunning = true
        }
        await store.receive(\.launchPreparationFinished) {
            $0.didFinishLaunchPreparation = true
        }
        await store.send(.appLogsPump(.pausePump)) {
            $0.appLogsPumpState.isPumpRunning = false
        }
        await store.finish()
    }

    // MARK: The deferred launch

    @MainActor
    @Test
    func confirmingTheAgeRunsTheDeferredLaunchOnce() async {
        let spy = DownloadClientSpy()
        let store = Self.makeAppStore(ageDeclarationVersion: nil, dependencies: {
            $0.downloadClient = spy.client
        })

        await store.send(.appDelegate(.onLaunchFinish))
        await store.receive(\.appLogsPump.startPump) {
            $0.appLogsPumpState.isPumpRunning = true
        }
        await store.receive(\.launchPreparationFinished) {
            $0.didFinishLaunchPreparation = true
        }
        await store.send(.onScenePhaseChange(.active)) {
            $0.recordedScenePhase = .active
        }
        #expect(spy.livenessObservations.value == 0)
        #expect(spy.phaseReports.value.isEmpty)

        await store.send(.firstLaunch(.binding(.set(\.isDeclarationTicked, true)))) {
            $0.firstLaunch.isDeclarationTicked = true
        }
        await store.send(.firstLaunch(.ageWallContinue)) {
            $0.firstLaunch.$setting.withLock({ $0.ageDeclarationVersion = AgeDeclaration.currentVersion })
        }
        await store.receive(\.firstLaunch.delegate.ageConfirmed) {
            $0.didRunDeferredLaunch = true
            $0.recordedScenePhase = nil
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.receive(\.setting.loadUserSettings)

        // A second confirmation, however it arrives, runs nothing again.
        await store.send(.firstLaunch(.delegate(.ageConfirmed)))
        await store.send(.launchPreparationFinished)
        await store.send(.appLogsPump(.pausePump))
        await store.skipReceivedActions(strict: false)
        await store.finish()

        #expect(spy.livenessObservations.value == 1)
        #expect(spy.phaseReports.value == [false])
    }

    @MainActor
    @Test
    func aSecondConfirmationReceivesNothing() async {
        let store = Self.makeAppStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            state: {
                $0.didFinishLaunchPreparation = true
                $0.didRunDeferredLaunch = true
            },
            dependencies: {
                $0.analyticsClient = .unimplemented
                $0.downloadClient = DownloadClient()
            }
        )

        await store.send(.firstLaunch(.delegate(.ageConfirmed)))
        await store.send(.launchPreparationFinished)
        await store.finish()
    }

    // The confirmation can beat the cookie maintenance; settings must still load after it, so the
    // deferred launch waits for the preparation and runs from there.
    @MainActor
    @Test
    func aConfirmationBeforeThePreparationFinishesWaitsForIt() async {
        let spy = DownloadClientSpy()
        let store = Self.makeAppStore(ageDeclarationVersion: AgeDeclaration.currentVersion, dependencies: {
            $0.downloadClient = spy.client
        })

        await store.send(.firstLaunch(.delegate(.ageConfirmed)))
        #expect(spy.livenessObservations.value == 0)

        await store.send(.launchPreparationFinished) {
            $0.didFinishLaunchPreparation = true
            $0.didRunDeferredLaunch = true
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.receive(\.setting.loadUserSettings)
        await store.skipReceivedActions(strict: false)
        await store.finish()
        #expect(spy.livenessObservations.value == 1)
        #expect(spy.phaseReports.value.isEmpty)
    }

    @MainActor
    @Test
    func anUnlockedLaunchRunsTheDeferredLaunchAtOnce() async {
        let spy = DownloadClientSpy()
        let store = Self.makeAppStore(ageDeclarationVersion: AgeDeclaration.currentVersion, dependencies: {
            $0.downloadClient = spy.client
        })

        await store.send(.appDelegate(.onLaunchFinish)) {
            $0.didRunDeferredLaunch = true
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.receive(\.setting.loadUserSettings)
        await store.send(.firstLaunch(.delegate(.ageConfirmed)))
        await store.send(.appLogsPump(.pausePump))
        await store.skipReceivedActions(strict: false)
        await store.finish()

        #expect(!store.state.didFinishLaunchPreparation)
        #expect(spy.livenessObservations.value == 1)
        #expect(spy.phaseReports.value.isEmpty)
    }

    @MainActor
    @Test
    func anUnlockedScenePhaseReachesTheDownloadClientDirectly() async {
        let spy = DownloadClientSpy()
        let store = Self.makeAppStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            state: { $0.recordedScenePhase = .active },
            dependencies: { $0.downloadClient = spy.client }
        )

        await store.send(.onScenePhaseChange(.background)) {
            $0.scenePhase = .background
            $0.hasEnteredBackground = true
            $0.recordedScenePhase = nil
        }
        await store.finish()
        #expect(spy.phaseReports.value == [true])
    }

    // MARK: The analytics level

    @MainActor
    @Test(arguments: AnalyticsLevel.allCases)
    func anUnlockedLaunchWithAStoredLevelAppliesItOnce(level: AnalyticsLevel) async {
        let analytics = AnalyticsClientSpy()
        let store = Self.makeAppStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            analyticsLevel: level,
            dependencies: { $0.analyticsClient = analytics.client }
        )

        await store.send(.appDelegate(.onLaunchFinish)) {
            $0.didRunDeferredLaunch = true
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.receive(\.setting.loadUserSettings)
        await store.send(.firstLaunch(.delegate(.ageConfirmed)))
        await store.send(.appLogsPump(.pausePump))
        await store.skipReceivedActions(strict: false)
        await store.finish()

        #expect(analytics.appliedLevels.value == [level])
        // A relaunch with a stored level is not a first launch: the stored level is applied and nothing is sent.
        #expect(analytics.sentSignals.value.isEmpty)
    }

    @MainActor
    @Test(arguments: AnalyticsLevel.allCases)
    func anUnlockedLaunchWithNoLevelAppliesNothingUntilTheChoice(level: AnalyticsLevel) async {
        let analytics = AnalyticsClientSpy()
        let store = Self.makeAppStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            dependencies: { $0.analyticsClient = analytics.client }
        )

        await store.send(.appDelegate(.onLaunchFinish)) {
            $0.didRunDeferredLaunch = true
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.receive(\.setting.loadUserSettings)
        await store.skipReceivedActions(strict: false)
        #expect(analytics.appliedLevels.value.isEmpty)

        await store.send(.firstLaunch(.analyticsContinue(level)))
        await store.receive(\.firstLaunch.delegate.levelChosen, level)
        await store.send(.appLogsPump(.pausePump))
        await store.skipReceivedActions(strict: false)
        await store.finish()

        #expect(analytics.appliedLevels.value == [level])
    }

    // The age wall and the choice in one first launch: confirming the age with no level applies
    // nothing, and the choice applies the level once.
    @MainActor
    @Test
    func aFirstLaunchAppliesTheLevelOnlyWhenItIsChosen() async {
        let analytics = AnalyticsClientSpy()
        let store = Self.makeAppStore(ageDeclarationVersion: nil, dependencies: {
            $0.analyticsClient = analytics.client
        })

        await store.send(.launchPreparationFinished) {
            $0.didFinishLaunchPreparation = true
        }
        await store.send(.firstLaunch(.binding(.set(\.isDeclarationTicked, true)))) {
            $0.firstLaunch.isDeclarationTicked = true
        }
        await store.send(.firstLaunch(.ageWallContinue)) {
            $0.firstLaunch.$setting.withLock({ $0.ageDeclarationVersion = AgeDeclaration.currentVersion })
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.receive(\.firstLaunch.delegate.ageConfirmed)
        await store.receive(\.setting.loadUserSettings)
        await store.skipReceivedActions(strict: false)
        #expect(analytics.appliedLevels.value.isEmpty)

        await store.send(.firstLaunch(.analyticsContinue(.minimal)))
        await store.receive(\.firstLaunch.delegate.levelChosen, .minimal)
        await store.skipReceivedActions(strict: false)
        await store.finish()

        #expect(analytics.appliedLevels.value == [.minimal])
        // Minimal sends no app signal, so the choice of it sends none either, and the wall sent none before.
        #expect(analytics.sentSignals.value.isEmpty)
    }

    // A choice reported before the deferred launch has run is applied by it, from storage, once.
    @MainActor
    @Test
    func aChoiceBeforeTheDeferredLaunchIsAppliedByItOnce() async {
        let analytics = AnalyticsClientSpy()
        let store = Self.makeAppStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            analyticsLevel: .basic,
            dependencies: { $0.analyticsClient = analytics.client }
        )

        // The choice is remembered, so the deferred launch can report the first launch after it applies the level.
        await store.send(.firstLaunch(.delegate(.levelChosen(.basic)))) {
            $0.pendingFirstLaunchLevel = .basic
        }
        #expect(analytics.appliedLevels.value.isEmpty)

        await store.send(.launchPreparationFinished) {
            $0.didFinishLaunchPreparation = true
            $0.didRunDeferredLaunch = true
            $0.pendingFirstLaunchLevel = nil
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.receive(\.setting.loadUserSettings)
        await store.skipReceivedActions(strict: false)
        await store.finish()

        #expect(analytics.appliedLevels.value == [.basic])
    }

    // MARK: First launch completed (20-12)

    // Both orders of the choice and the deferred launch (20-12 note a): the signal is sent once, after the level is
    // applied, and only for a level that sends it. Minimal sends nothing; its install signal is the client's.
    @MainActor
    @Test(arguments: AnalyticsLevel.allCases)
    func aChoiceAfterTheDeferredLaunchSendsFirstLaunchCompletedAfterApplyingTheLevel(level: AnalyticsLevel) async {
        let analytics = AnalyticsClientSpy()
        let store = Self.makeAppStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            dependencies: { $0.analyticsClient = analytics.client }
        )

        await store.send(.appDelegate(.onLaunchFinish)) {
            $0.didRunDeferredLaunch = true
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.receive(\.setting.loadUserSettings)
        await store.skipReceivedActions(strict: false)
        // The launch alone, with no level chosen yet, sent and applied nothing.
        #expect(analytics.calls.value.isEmpty)

        await store.send(.firstLaunch(.analyticsContinue(level)))
        await store.receive(\.firstLaunch.delegate.levelChosen, level)
        await store.send(.appLogsPump(.pausePump))
        await store.skipReceivedActions(strict: false)
        await store.finish()

        let completed: [AnalyticsClientSpy.Call] = level == .minimal ? [] : [.send(.firstLaunchCompleted(level: level))]
        #expect(analytics.calls.value == [.apply(level)] + completed)
    }

    @MainActor
    @Test(arguments: AnalyticsLevel.allCases)
    func aChoiceBeforeTheDeferredLaunchSendsFirstLaunchCompletedOnceAfterItsApply(level: AnalyticsLevel) async {
        let analytics = AnalyticsClientSpy()
        let store = Self.makeAppStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            analyticsLevel: level,
            dependencies: { $0.analyticsClient = analytics.client }
        )

        await store.send(.firstLaunch(.delegate(.levelChosen(level)))) {
            $0.pendingFirstLaunchLevel = level
        }
        #expect(analytics.calls.value.isEmpty)

        await store.send(.launchPreparationFinished) {
            $0.didFinishLaunchPreparation = true
            $0.didRunDeferredLaunch = true
            $0.pendingFirstLaunchLevel = nil
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.receive(\.setting.loadUserSettings)
        await store.skipReceivedActions(strict: false)
        await store.finish()

        let completed: [AnalyticsClientSpy.Call] = level == .minimal ? [] : [.send(.firstLaunchCompleted(level: level))]
        #expect(analytics.calls.value == [.apply(level)] + completed)
    }

    // The age wall comes first and sends nothing of its own: confirming the age, with no level chosen, sends nothing.
    @MainActor
    @Test
    func confirmingTheAgeSendsNothing() async {
        let analytics = AnalyticsClientSpy()
        let store = Self.makeAppStore(ageDeclarationVersion: nil, dependencies: {
            $0.analyticsClient = analytics.client
        })

        await store.send(.launchPreparationFinished) {
            $0.didFinishLaunchPreparation = true
        }
        await store.send(.firstLaunch(.binding(.set(\.isDeclarationTicked, true)))) {
            $0.firstLaunch.isDeclarationTicked = true
        }
        await store.send(.firstLaunch(.ageWallContinue)) {
            $0.firstLaunch.$setting.withLock({ $0.ageDeclarationVersion = AgeDeclaration.currentVersion })
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.receive(\.firstLaunch.delegate.ageConfirmed)
        await store.receive(\.setting.loadUserSettings)
        await store.skipReceivedActions(strict: false)
        await store.finish()

        #expect(analytics.calls.value.isEmpty)
    }

    // MARK: Links opened while locked

    @MainActor
    @Test
    func aLinkOpenedWhileLockedIsQueuedAndTheLatestWins() async throws {
        let first = try #require(URL(string: "https://e-hentai.org/g/1/first/"))
        let second = try #require(URL(string: "https://e-hentai.org/g/2/second/"))
        let store = Self.makeAppStore(ageDeclarationVersion: nil, dependencies: {
            $0.analyticsClient = .unimplemented
            $0.downloadClient = DownloadClient()
        })

        await store.send(.openURL(first)) {
            $0.pendingDeepLink = first
        }
        await store.send(.openURL(second)) {
            $0.pendingDeepLink = second
        }
        // Locked, the settings never load, so nothing routes it yet.
        await store.send(.runLaunchAutomation)
        await store.finish()
    }

    @MainActor
    @Test
    func aQueuedLinkWaitsForTheSettingsToLoad() async throws {
        let url = try #require(URL(string: "https://example.com/not-a-gallery"))
        let store = Self.makeAppStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            state: { $0.pendingDeepLink = url }
        )

        await store.send(.runLaunchAutomation)
        #expect(store.state.pendingDeepLink == url)
        await store.finish()
    }

    // An unsupported link keeps the routing observable without a gallery fetch: it lands as the
    // unsupported-link toast, which proves `handleDeepLink` ran.
    @MainActor
    @Test
    func aQueuedLinkIsRoutedOnceAfterTheSettingsLoad() async throws {
        let url = try #require(URL(string: "https://example.com/not-a-gallery"))
        let store = Self.makeAppStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            state: {
                $0.pendingDeepLink = url
                $0.settingState.hasLoadedInitialSetting = true
            }
        )

        await store.send(.runLaunchAutomation) {
            $0.pendingDeepLink = nil
        }
        await store.receive(\.presentation.handleDeepLink) {
            $0.presentationState.toast = .error(
                ErrorInfo(error: .unsupportedDeepLink, context: .unsupportedLink(url: url))
            )
        }
        await store.send(.runLaunchAutomation)
        await store.finish()
    }

    @MainActor
    @Test
    func anUnlockedLinkRoutesAtOnceAndReplacesAQueuedOne() async throws {
        let queued = try #require(URL(string: "https://example.com/older"))
        let url = try #require(URL(string: "https://example.com/not-a-gallery"))
        let store = Self.makeAppStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            state: { $0.pendingDeepLink = queued }
        )

        await store.send(.openURL(url)) {
            $0.pendingDeepLink = nil
        }
        await store.receive(\.presentation.handleDeepLink) {
            $0.presentationState.toast = .error(
                ErrorInfo(error: .unsupportedDeepLink, context: .unsupportedLink(url: url))
            )
        }
        await store.finish()
    }

    // MARK: FirstLaunchReducer

    @MainActor
    @Test(arguments: [
        StoredAnswers(version: nil, level: nil, step: .ageWall),
        StoredAnswers(version: nil, level: .full, step: .ageWall),
        StoredAnswers(version: 0, level: .minimal, step: .ageWall),
        StoredAnswers(version: 2, level: nil, step: .ageWall),
        StoredAnswers(version: 1, level: nil, step: .analyticsChoice),
        StoredAnswers(version: 1, level: .minimal, step: .complete),
        StoredAnswers(version: 1, level: .basic, step: .complete),
        StoredAnswers(version: 1, level: .full, step: .complete)
    ])
    func theStepIsDerivedFromTheStoredAnswers(answers: StoredAnswers) {
        let state = Self.makeFirstLaunchState(version: answers.version, level: answers.level)

        #expect(state.step == answers.step)
        #expect(!state.isDeclarationTicked)
        #expect(state.selectedLevel == nil)
    }

    @MainActor
    @Test
    func continueDoesNothingUntilTheDeclarationIsTicked() async {
        let store = Self.makeFirstLaunchStore(version: nil, level: nil)

        await store.send(.ageWallContinue)
        #expect(store.state.setting.ageDeclarationVersion == nil)
        #expect(store.state.step == .ageWall)
    }

    @MainActor
    @Test
    func continueWithTheTickStoresTheCurrentVersionAndReportsIt() async {
        let store = Self.makeFirstLaunchStore(version: nil, level: nil)

        await store.send(.binding(.set(\.isDeclarationTicked, true))) {
            $0.isDeclarationTicked = true
        }
        await store.send(.ageWallContinue) {
            $0.$setting.withLock({ $0.ageDeclarationVersion = AgeDeclaration.currentVersion })
        }
        await store.receive(\.delegate.ageConfirmed)
        #expect(store.state.step == .analyticsChoice)
    }

    @MainActor
    @Test
    func aStaleVersionIsReplacedByTheCurrentOne() async {
        let store = Self.makeFirstLaunchStore(version: 0, level: .basic)

        await store.send(.binding(.set(\.isDeclarationTicked, true))) {
            $0.isDeclarationTicked = true
        }
        await store.send(.ageWallContinue) {
            $0.$setting.withLock({ $0.ageDeclarationVersion = AgeDeclaration.currentVersion })
        }
        await store.receive(\.delegate.ageConfirmed)
        #expect(store.state.step == .complete)
    }

    @MainActor
    @Test(arguments: AnalyticsLevel.allCases)
    func choosingALevelStoresItAndReportsIt(level: AnalyticsLevel) async {
        let store = Self.makeFirstLaunchStore(version: AgeDeclaration.currentVersion, level: nil)

        await store.send(.analyticsContinue(level)) {
            $0.selectedLevel = level
            $0.$setting.withLock({ $0.analyticsLevel = level })
        }
        await store.receive(\.delegate.levelChosen, level)
        #expect(store.state.step == .complete)
    }

    @MainActor
    @Test
    func theChoiceIsUnreachableBeforeTheAgeWall() async {
        let store = Self.makeFirstLaunchStore(version: nil, level: nil)

        await store.send(.analyticsContinue(.full))
        #expect(store.state.setting.analyticsLevel == nil)
    }

    @MainActor
    @Test
    func aConfirmedWallIgnoresAnotherContinue() async {
        let store = Self.makeFirstLaunchStore(version: AgeDeclaration.currentVersion, level: nil)

        await store.send(.binding(.set(\.isDeclarationTicked, true))) {
            $0.isDeclarationTicked = true
        }
        await store.send(.ageWallContinue)
    }

    // MARK: Analytics intro

    // The intro joins `consent.body` and `consent.footer` (D-06g): a space where sentences are
    // spaced, nothing after the full-width stops of ja and zh.
    @Test(arguments: [
        ("en", " "), ("de", " "), ("ko", " "), ("ja", ""), ("zh", ""), (nil, " ")
    ] as [(String?, String)])
    func theIntroSeparatorFollowsTheLanguage(languageCode: String?, separator: String) {
        #expect(AnalyticsChoiceView.introSeparator(languageCode: languageCode) == separator)
    }

    // A build that reports crashes ends the intro with the crash reports sentence, after the footer, joined like the
    // other sentences; a build without crash reporting leaves it out.
    @Test(arguments: [
        ("en", "Body. Footer. Crashes."), ("ja", "Body.Footer.Crashes.")
    ] as [(String?, String)])
    func aBuildThatReportsCrashesEndsTheIntroWithThem(languageCode: String?, intro: String) {
        #expect(AnalyticsChoiceView.intro(
            body: "Body.", footer: "Footer.", crashReports: "Crashes.", languageCode: languageCode
        ) == intro)
    }

    @Test
    func aBuildWithoutCrashReportingLeavesThemOut() {
        #expect(AnalyticsChoiceView.intro(
            body: "Body.", footer: "Footer.", crashReports: nil, languageCode: "en"
        ) == "Body. Footer.")
    }

    // MARK: visionOS Setup Assistant parity

    @Test
    func ageRangeRestrictedFootnoteVisionOSResolvesSettingsWording() {
        let resolved = String(localized: AgeRestrictedView.visionFootnoteResource)
        let expected =
            "If you chose not to share your age range, you can allow sharing in Settings and return to EhPanda."
        #expect(!resolved.isEmpty)
        #expect(resolved == expected)
    }

    @Test(arguments: [
        AnalyticsKeyboardStep(current: nil, offset: 1, expected: .minimal),
        AnalyticsKeyboardStep(current: nil, offset: -1, expected: .full),
        AnalyticsKeyboardStep(current: .minimal, offset: 1, expected: .basic),
        AnalyticsKeyboardStep(current: .minimal, offset: -1, expected: .full),
        AnalyticsKeyboardStep(current: .basic, offset: 1, expected: .full),
        AnalyticsKeyboardStep(current: .basic, offset: -1, expected: .minimal),
        AnalyticsKeyboardStep(current: .full, offset: 1, expected: .minimal),
        AnalyticsKeyboardStep(current: .full, offset: -1, expected: .basic)
    ])
    func nextAnalyticsLevelWrapsAcrossAllCases(step: AnalyticsKeyboardStep) {
        #expect(AnalyticsChoiceView.nextAnalyticsLevel(from: step.current, offset: step.offset) == step.expected)
    }
}

// MARK: Helpers
private extension FirstLaunchGateTests {
    /// An `AppReducer` store over fresh storage, with the age and analytics answers stored as given. Every client the
    /// tested paths reach is a no-op unless `dependencies` replaces it; `state` edits the initial state.
    @MainActor
    static func makeAppStore(
        ageDeclarationVersion: Int?,
        analyticsLevel: AnalyticsLevel? = nil,
        state configure: (inout AppReducer.State) -> Void = { _ in },
        dependencies: @escaping (inout DependencyValues) -> Void = { _ in }
    ) -> TestStoreOf<AppReducer> {
        let inMemoryStorage = InMemoryStorage()

        return withDependencies {
            $0.defaultInMemoryStorage = inMemoryStorage
        } operation: {
            var initialState = AppReducer.State()
            // The Setting tab presents nothing when the settings load, which keeps the tab fetches
            // out of the deferred-launch cases. On macOS, pre-seeding `popularGalleries` keeps the
            // Home sidebar presentation from emitting fetches or empty-list signals.
            initialState.tabBarState.tabBarItemType = .setting
            initialState.homeState.popularGalleries = [.preview]
            initialState.settingState.$setting.withLock {
                // No mask intensity, so an inactive phase leaves the blur where it starts.
                $0 = Setting(privacyMaskIntensity: 0)
                $0.ageDeclarationVersion = ageDeclarationVersion
                $0.analyticsLevel = analyticsLevel
            }
            initialState.$privacyMaskBlur.withLock({ $0 = 0 })
            initialState.appLogsPumpState.$currentRun.withLock {
                $0 = RunLogFile(
                    url: URL(filePath: "/tmp/app-feature-tests.jsonl"),
                    date: Date(timeIntervalSince1970: 0),
                    runCount: 1
                )
            }
            configure(&initialState)

            return TestStore(
                initialState: initialState,
                reducer: AppReducer.init,
                withDependencies: {
                    $0.analyticsClient = .noop
                    $0.appLaunchAutomationClient = .none
                    $0.applicationClient = .noop
                    $0.continuousClock = TestClock()
                    $0.cookieClient = .noop
                    $0.date = .constant(.distantPast)
                    $0.defaultInMemoryStorage = inMemoryStorage
                    $0.dfClient = .noop
                    $0.downloadClient = .noop
                    $0.hapticsClient = .noop
                    $0.homeClient = .noop
                    $0.libraryClient = .noop
                    $0.logsClient = .noop
                    $0.userDefaultsClient = .noop
                    dependencies(&$0)
                }
            )
        }
    }

    @MainActor
    static func makeFirstLaunchState(version: Int?, level: AnalyticsLevel?) -> FirstLaunchReducer.State {
        let state = FirstLaunchReducer.State()
        state.$setting.withLock {
            $0.ageDeclarationVersion = version
            $0.analyticsLevel = level
        }
        return state
    }

    @MainActor
    static func makeFirstLaunchStore(version: Int?, level: AnalyticsLevel?) -> TestStoreOf<FirstLaunchReducer> {
        let state = FirstLaunchReducer.State()
        state.$setting.withLock {
            $0.ageDeclarationVersion = version
            $0.analyticsLevel = level
        }
        return TestStore(initialState: state, reducer: FirstLaunchReducer.init)
    }
}

struct StoredAnswers: Sendable {
    let version: Int?
    let level: AnalyticsLevel?
    let step: FirstLaunchReducer.Step
}

struct AnalyticsKeyboardStep: Sendable {
    let current: AnalyticsLevel?
    let offset: Int
    let expected: AnalyticsLevel
}

/// Counts the deferred launch's download-client calls; every other endpoint stays a no-op.
private struct DownloadClientSpy {
    let livenessObservations = LockIsolated(0)
    let phaseReports = LockIsolated<[Bool]>([])

    var client: DownloadClient {
        var client = DownloadClient.noop
        client.observeContinuedSessionLiveness = { [livenessObservations] in
            livenessObservations.withValue({ $0 += 1 })
            return AsyncStream { $0.finish() }
        }
        client.setIsInBackground = { [phaseReports] isInBackground in
            phaseReports.withValue({ $0.append(isInBackground) })
        }
        return client
    }
}

/// Records every level the analytics client is asked to apply and every signal it is asked to send, and the order
/// the two came in.
private struct AnalyticsClientSpy {
    enum Call: Equatable {
        case apply(AnalyticsLevel?)
        case send(AnalyticsSignal)
    }

    let appliedLevels = LockIsolated<[AnalyticsLevel?]>([])
    let sentSignals = LockIsolated<[AnalyticsSignal]>([])
    let calls = LockIsolated<[Call]>([])

    var client: AnalyticsClient {
        var client = AnalyticsClient.noop
        client.apply = { [appliedLevels, calls] level in
            appliedLevels.withValue({ $0.append(level) })
            calls.withValue({ $0.append(.apply(level)) })
        }
        client.send = { [sentSignals, calls] signal in
            sentSignals.withValue({ $0.append(signal) })
            calls.withValue({ $0.append(.send(signal)) })
        }
        return client
    }
}

/// The title widow guard shared by the first-launch titles and the Blocked Users empty state (UI-SPEC C-3, lead
/// decision).
@Suite(.isolatedAppStorage)
struct TitleWidowGuardTests {
    private let noBreakSpace = String(TitleWidowGuard.noBreakSpace)

    @Test
    func joinsTheLastTwoWordsWhenTheyFit() {
        let measured = LockIsolated<[String]>([])
        let guarded = TitleWidowGuard.guarded("EhPanda ist nur für Erwachsene", languageCode: "de") { unit in
            measured.withValue({ $0.append(unit) })
            return true
        }
        #expect(guarded == "EhPanda ist nur für\(noBreakSpace)Erwachsene")
        #expect(measured.value == ["für\(noBreakSpace)Erwachsene"])
        #expect(guarded.replacingOccurrences(of: noBreakSpace, with: " ") == "EhPanda ist nur für Erwachsene")
    }

    @Test
    func joinsATwoWordTitle() {
        let guarded = TitleWidowGuard.guarded("Hello world", languageCode: "en") { _ in true }
        #expect(guarded == "Hello\(noBreakSpace)world")
    }

    @Test
    func leavesTheTitleWhenThePairDoesNotFit() {
        let title = "Choose what EhPanda shares"
        #expect(TitleWidowGuard.guarded(title, languageCode: "en") { _ in false } == title)
    }

    @Test(arguments: ["EhPanda", "", "EhPanda は成人向けです", "选择 EhPanda 分享的内容"])
    func leavesSingleWordEmptyAndCJKTitles(_ title: String) {
        let languageCode = title.contains("は") ? "ja" : title.contains("选") ? "zh" : "en"
        let measured = LockIsolated(false)
        let guarded = TitleWidowGuard.guarded(title, languageCode: languageCode) { _ in
            measured.setValue(true)
            return true
        }
        #expect(guarded == title)
        #expect(!measured.value)
    }

    @Test
    func aTitleNotYetLaidOutIsLeftAsWritten() {
        let title = "You haven't blocked anyone."
        #expect(
            TitleWidowGuard.guarded(title, width: 0, textStyle: .title3, bold: true, dynamicTypeSize: .large) == title
        )
    }

    @Test
    func aWidthMeasuresThePairInTheGivenFont() {
        let pairWidth = ceil(titleWidowGuardWidth(
            of: "blocked\(noBreakSpace)anyone.", textStyle: .title3, bold: true, dynamicTypeSize: .large
        ))
        let title = "You haven't blocked anyone."
        let joined = TitleWidowGuard.guarded(
            title, width: pairWidth, textStyle: .title3, bold: true, dynamicTypeSize: .large
        )
        let left = TitleWidowGuard.guarded(
            title, width: pairWidth - 1, textStyle: .title3, bold: true, dynamicTypeSize: .large
        )
        // The suite runs in English, so the language check lets the pair through.
        #expect(joined == "You haven't blocked\(noBreakSpace)anyone.")
        #expect(left == title)
    }

    @Test
    func joinsAKoreanTitle() {
        let guarded = TitleWidowGuard.guarded("EhPanda는 성인용입니다", languageCode: "ko") { _ in true }
        #expect(guarded == "EhPanda는\(noBreakSpace)성인용입니다")
    }
}
