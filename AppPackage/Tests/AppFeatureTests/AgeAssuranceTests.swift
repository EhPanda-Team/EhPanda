import AgeAssuranceClient
import AnalyticsClient
@testable import AppFeature
import AppLaunchAutomationClient
import ApplicationClient
import AppModels
import ClipboardClient
import ComposableArchitecture
import CookieClient
import DFClient
import DownloadClient
import Foundation
import HapticsClient
import HomeFeature
import LibraryClient
import LogsClient
import Resources
import SettingFeature
import Sharing
import SwiftUI
import Testing
import TestingSupport
@testable import UserDefaultsClient

@Suite(.isolatedAppStorage)
struct AgeAssuranceTests {
    @MainActor
    @Test
    func nonRegulatedRegionUnlocksAppAndRunsDeferredLaunch() async {
        let spy = DownloadSpy()
        let store = Self.makeStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            isAgeAssurancePending: true,
            didFinishLaunchPreparation: true,
            dependencies: {
                $0.ageAssuranceClient = AgeAssuranceClient { .notRequired }
                $0.downloadClient = spy.client
            }
        )

        await store.send(.checkAgeAssurance)
        await store.receive(\.ageAssuranceCompleted, .notRequired) {
            $0.isAgeAssurancePending = false
            $0.isAgeRestricted = false
            $0.didRunDeferredLaunch = true
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.receive(\.setting.loadUserSettings)
        await store.skipReceivedActions(strict: false)
        await store.finish()

        #expect(store.state.isUnlocked)
        #expect(!store.state.isAgeRestricted)
        #expect(spy.livenessObservations.value == 1)
    }

    @MainActor
    @Test
    func regulatedRegionEighteenPlusUnlocksApp() async {
        let spy = DownloadSpy()
        let store = Self.makeStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            isAgeAssurancePending: true,
            didFinishLaunchPreparation: true,
            dependencies: {
                $0.ageAssuranceClient = AgeAssuranceClient { .allowed }
                $0.downloadClient = spy.client
            }
        )

        await store.send(.checkAgeAssurance)
        await store.receive(\.ageAssuranceCompleted, .allowed) {
            $0.isAgeAssurancePending = false
            $0.isAgeRestricted = false
            $0.didRunDeferredLaunch = true
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.receive(\.setting.loadUserSettings)
        await store.skipReceivedActions(strict: false)
        await store.finish()

        #expect(store.state.isUnlocked)
        #expect(!store.state.isAgeRestricted)
        #expect(spy.livenessObservations.value == 1)
    }

    @MainActor
    @Test
    func regulatedRegionUnderEighteenBlocksAppWithZeroNetworkAnalyticsOrDefaults() async throws {
        let analyticsSpy = AnalyticsSpy()
        let suiteName = "AgeAssuranceTests-\(UUID().uuidString)"
        let isolatedDefaults = try #require(UserDefaults(suiteName: suiteName))
        defer { removeIsolatedUserDefaultsSuite(isolatedDefaults, named: suiteName) }

        let store = withDependencies {
            $0.defaultAppStorage = isolatedDefaults
        } operation: {
            Self.makeStore(
                ageDeclarationVersion: AgeDeclaration.currentVersion,
                analyticsLevel: .full,
                isAgeAssurancePending: true,
                didFinishLaunchPreparation: true,
                dependencies: {
                    $0.defaultAppStorage = isolatedDefaults
                    $0.ageAssuranceClient = AgeAssuranceClient { .restricted }
                    $0.analyticsClient = analyticsSpy.client
                    $0.downloadClient = DownloadClient()
                    $0.userDefaultsClient = UserDefaultsClient(
                        getValue: { _ in nil },
                        setValue: { _, _ in Issue.record("Unexpected UserDefaultsClient write") }
                    )
                }
            )
        }

        let persistedBefore = isolatedDefaults.persistentDomain(forName: suiteName) ?? [:]

        await store.send(.checkAgeAssurance)
        await store.receive(\.ageAssuranceCompleted, .restricted) {
            $0.isAgeAssurancePending = false
            $0.isAgeRestricted = true
        }
        await store.finish()

        #expect(store.state.isAgeRestricted)
        #expect(!store.state.isUnlocked)
        #expect(!store.state.didRunDeferredLaunch)
        #expect(analyticsSpy.calls.value == 0)

        let persistedAfter = isolatedDefaults.persistentDomain(forName: suiteName) ?? [:]
        #expect(Set(persistedAfter.keys) == Set(persistedBefore.keys))
    }

    @MainActor
    @Test
    func regulatedRegionDeclinedBlocksAppOnFirstLaunchWithoutOpeningGate() async {
        let store = Self.makeStore(
            ageDeclarationVersion: nil,
            isAgeAssurancePending: true,
            didFinishLaunchPreparation: true,
            dependencies: {
                $0.ageAssuranceClient = AgeAssuranceClient { .restricted }
                $0.analyticsClient = .unimplemented
                $0.downloadClient = DownloadClient()
            }
        )

        await store.send(.checkAgeAssurance)
        await store.receive(\.ageAssuranceCompleted, .restricted) {
            $0.isAgeAssurancePending = false
            $0.isAgeRestricted = true
        }
        await store.finish()

        #expect(store.state.isAgeRestricted)
        #expect(store.state.isAgeAssuranceBlocked)
        #expect(!store.state.isUnlocked)
    }

    @MainActor
    @Test
    func foregroundReturnRecheckUnlocksAfterUserEnablesSharingInSettings() async {
        let currentStatus = LockIsolated<AgeAssuranceStatus>(.restricted)
        let spy = DownloadSpy()

        let store = Self.makeStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            isAgeAssurancePending: true,
            didFinishLaunchPreparation: true,
            dependencies: {
                $0.ageAssuranceClient = AgeAssuranceClient {
                    currentStatus.value
                }
                $0.downloadClient = spy.client
            }
        )

        await store.send(.checkAgeAssurance)
        await store.receive(\.ageAssuranceCompleted, .restricted) {
            $0.isAgeAssurancePending = false
            $0.isAgeRestricted = true
        }
        #expect(!store.state.isUnlocked)
        #expect(spy.livenessObservations.value == 0)

        // User allows age-range sharing in Settings and returns to foreground.
        currentStatus.setValue(.allowed)
        await store.send(.onScenePhaseChange(.active)) {
            $0.recordedScenePhase = .active
        }
        await store.receive(\.ageAssuranceCompleted, .allowed) {
            $0.isAgeRestricted = false
            $0.didRunDeferredLaunch = true
            $0.recordedScenePhase = nil
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.receive(\.setting.loadUserSettings)
        await store.skipReceivedActions(strict: false)
        await store.finish()

        #expect(!store.state.isAgeRestricted)
        #expect(store.state.isUnlocked)
        #expect(spy.livenessObservations.value == 1)
    }

    @MainActor
    @Test
    func macOSDidBecomeActiveRecheckUnlocksAfterEnablingSharingInSystemSettings() async {
        let currentStatus = LockIsolated<AgeAssuranceStatus>(.restricted)
        let spy = DownloadSpy()

        let store = Self.makeStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            isAgeAssurancePending: false,
            isAgeRestricted: true,
            didFinishLaunchPreparation: true,
            dependencies: {
                $0.ageAssuranceClient = AgeAssuranceClient {
                    currentStatus.value
                }
                $0.downloadClient = spy.client
            }
        )

        currentStatus.setValue(.allowed)
        await store.send(.appDelegate(.didBecomeActive))
        await store.receive(\.ageAssuranceCompleted, .allowed) {
            $0.isAgeRestricted = false
            $0.didRunDeferredLaunch = true
        }
        store.exhaustivity = .off(showSkippedAssertions: false)
        await store.receive(\.setting.loadUserSettings)
        await store.skipReceivedActions(strict: false)
        await store.finish()

        #expect(!store.state.isAgeRestricted)
        #expect(store.state.isUnlocked)
        #expect(spy.livenessObservations.value == 1)
    }

    @MainActor
    @Test
    func restrictedStateBlocksForegroundGreetingAndClipboardDetectionEvenIfSettingsLoaded() async {
        let clipboardCalls = LockIsolated(0)
        let store = Self.makeStore(
            ageDeclarationVersion: AgeDeclaration.currentVersion,
            isAgeRestricted: true,
            hasLoadedInitialSetting: true,
            dependencies: {
                $0.ageAssuranceClient = AgeAssuranceClient { .restricted }
                $0.clipboardClient = ClipboardClient(
                    url: {
                        clipboardCalls.withValue({ $0 += 1 })
                        return nil
                    },
                    changeCount: {
                        clipboardCalls.withValue({ $0 += 1 })
                        return 0
                    },
                    saveText: { _ in },
                    saveImage: { _, _ in },
                    saveImageData: { _ in false }
                )
            }
        )

        await store.send(.onScenePhaseChange(.active)) {
            $0.recordedScenePhase = .active
        }
        await store.finish()
        #expect(clipboardCalls.value == 0)
    }

    @Test
    func restrictedLocalizedCopyIsNonEmptyAndContainsNoEmDashes() {
        let resources: [LocalizedStringResource] = [
            .RLocalizable.ageRangeRestrictedTitle,
            .RLocalizable.ageRangeRestrictedBody,
            .RLocalizable.ageRangeRestrictedFootnoteIOS,
            .RLocalizable.ageRangeRestrictedFootnoteMacOS
        ]
        for resource in resources {
            let localized = String(localized: resource)
            #expect(!localized.isEmpty)
            #expect(!localized.contains("\u{2014}"))
        }
    }
}

private extension AgeAssuranceTests {
    @MainActor
    static func makeStore(
        ageDeclarationVersion: Int?,
        analyticsLevel: AnalyticsLevel? = nil,
        isAgeAssurancePending: Bool = false,
        isAgeRestricted: Bool = false,
        didFinishLaunchPreparation: Bool = false,
        hasLoadedInitialSetting: Bool = false,
        dependencies: @escaping (inout DependencyValues) -> Void = { _ in }
    ) -> TestStoreOf<AppReducer> {
        let inMemoryStorage = InMemoryStorage()

        return withDependencies {
            $0.defaultInMemoryStorage = inMemoryStorage
        } operation: {
            var initialState = AppReducer.State()
            initialState.tabBarState.tabBarItemType = .setting
            initialState.homeState.popularGalleries = [.preview]
            initialState.isAgeAssurancePending = isAgeAssurancePending
            initialState.isAgeRestricted = isAgeRestricted
            initialState.didFinishLaunchPreparation = didFinishLaunchPreparation
            initialState.settingState.hasLoadedInitialSetting = hasLoadedInitialSetting
            initialState.settingState.$setting.withLock {
                $0 = Setting(detectLinksFromClipboard: true, privacyMaskIntensity: 0)
                $0.ageDeclarationVersion = ageDeclarationVersion
                $0.analyticsLevel = analyticsLevel
            }
            initialState.$privacyMaskBlur.withLock({ $0 = 0 })
            initialState.appLogsPumpState.$currentRun.withLock {
                $0 = RunLogFile(
                    url: URL(filePath: "/tmp/age-assurance-tests.jsonl"),
                    date: Date(timeIntervalSince1970: 0),
                    runCount: 1
                )
            }

            return TestStore(
                initialState: initialState,
                reducer: AppReducer.init,
                withDependencies: {
                    $0.ageAssuranceClient = .noop
                    $0.analyticsClient = .noop
                    $0.appLaunchAutomationClient = .none
                    $0.applicationClient = .noop
                    $0.clipboardClient = .noop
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
}

private struct DownloadSpy {
    let livenessObservations = LockIsolated(0)

    var client: DownloadClient {
        var client = DownloadClient.noop
        client.observeContinuedSessionLiveness = { [livenessObservations] in
            livenessObservations.withValue({ $0 += 1 })
            return AsyncStream { $0.finish() }
        }
        return client
    }
}

private struct AnalyticsSpy {
    let calls = LockIsolated(0)

    var client: AnalyticsClient {
        var client = AnalyticsClient.noop
        client.apply = { [calls] _ in
            calls.withValue({ $0 += 1 })
        }
        client.send = { [calls] _ in
            calls.withValue({ $0 += 1 })
        }
        return client
    }
}
