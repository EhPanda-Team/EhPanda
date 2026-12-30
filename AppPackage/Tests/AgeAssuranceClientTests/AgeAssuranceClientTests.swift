@testable import AgeAssuranceClient
import ComposableArchitecture
import Foundation
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct AgeAssuranceClientTests {
    @Test
    func ineligibleRegionNeverRequestsAgeRangeAndReturnsNotRequired() async {
        let regulatoryChecked = LockIsolated(false)
        let promptCalled = LockIsolated(false)

        let status = await AgeAssuranceClient.evaluate(
            isEligibleForAgeFeatures: { false },
            requiresDeclaredAgeRange: {
                regulatoryChecked.setValue(true)
                return true
            },
            requestAgeRange: {
                promptCalled.setValue(true)
                return .declinedSharing
            }
        )

        #expect(status == .notRequired)
        #expect(!regulatoryChecked.value)
        #expect(!promptCalled.value)
    }

    @Test
    func nonRegulatedRegionNeverRequestsAgeRangeAndReturnsNotRequired() async {
        let promptCalled = LockIsolated(false)

        let status = await AgeAssuranceClient.evaluate(
            isEligibleForAgeFeatures: { true },
            requiresDeclaredAgeRange: { false },
            requestAgeRange: {
                promptCalled.setValue(true)
                return .declinedSharing
            }
        )

        #expect(status == .notRequired)
        #expect(!promptCalled.value)
    }

    @Test(arguments: [18, 19, 21])
    func regulatedRegionEighteenPlusReturnsAllowed(lowerBound: Int) async {
        let status = await AgeAssuranceClient.evaluate(
            isEligibleForAgeFeatures: { true },
            requiresDeclaredAgeRange: { true },
            requestAgeRange: { .sharing(lowerBound: lowerBound) }
        )

        #expect(status == .allowed)
    }

    @Test(arguments: [nil, 0, 12, 13, 16, 17] as [Int?])
    func regulatedRegionUnderEighteenReturnsRestricted(lowerBound: Int?) async {
        let status = await AgeAssuranceClient.evaluate(
            isEligibleForAgeFeatures: { true },
            requiresDeclaredAgeRange: { true },
            requestAgeRange: { .sharing(lowerBound: lowerBound) }
        )

        #expect(status == .restricted)
    }

    @Test
    func regulatedRegionDeclinedSharingReturnsRestricted() async {
        let status = await AgeAssuranceClient.evaluate(
            isEligibleForAgeFeatures: { true },
            requiresDeclaredAgeRange: { true },
            requestAgeRange: { .declinedSharing }
        )

        #expect(status == .restricted)
    }

    @Test
    func regulatedRegionDeclinedOnboardingErrorReturnsRestricted() async {
        let status = await AgeAssuranceClient.evaluate(
            isEligibleForAgeFeatures: { true },
            requiresDeclaredAgeRange: { true },
            requestAgeRange: { throw AgeAssuranceFailure.declinedOnboarding }
        )

        #expect(status == .restricted)
    }

    @Test
    func unavailablePresenterWindowReturnsPending() async {
        let status = await AgeAssuranceClient.evaluate(
            isEligibleForAgeFeatures: { true },
            requiresDeclaredAgeRange: { true },
            requestAgeRange: { throw AgeAssuranceFailure.windowUnavailable }
        )

        #expect(status == .pending)
    }

    @Test
    func visionOSFallbackSkipsChecksAndReturnsNotRequired() async {
        let eligibilityChecked = LockIsolated(false)
        let regulatoryChecked = LockIsolated(false)
        let promptCalled = LockIsolated(false)

        let status = await AgeAssuranceClient.evaluate(
            isVisionOS: true,
            isEligibleForAgeFeatures: {
                eligibilityChecked.setValue(true)
                return true
            },
            requiresDeclaredAgeRange: {
                regulatoryChecked.setValue(true)
                return true
            },
            requestAgeRange: {
                promptCalled.setValue(true)
                return .declinedSharing
            }
        )

        #expect(status == .notRequired)
        #expect(!eligibilityChecked.value)
        #expect(!regulatoryChecked.value)
        #expect(!promptCalled.value)
    }

    @Test(arguments: [
        ["XCODE_RUNNING_FOR_PREVIEWS": "1"],
        ["EHPANDA_VISUAL_TEST_HOST": "1"],
        ["EHPANDA_UITEST_STUB_NETWORK": "1"],
        ["APPSHOT_SCENE": "{}"],
        ["EHPANDA_CAPTURE_SCENE": "{}"]
    ])
    func skipsPromptForAutomatedAndPreviewEnvironments(environment: [String: String]) {
        #expect(AgeAssuranceClient.shouldSkipPrompt(environment: environment))
    }

    @Test
    func evaluationWritesZeroUserDefaultsKeys() async throws {
        let suiteName = "AgeAssuranceClientTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { removeIsolatedUserDefaultsSuite(defaults, named: suiteName) }

        let beforeKeys = Set((defaults.persistentDomain(forName: suiteName) ?? [:]).keys)

        _ = await AgeAssuranceClient.evaluate(
            isEligibleForAgeFeatures: { true },
            requiresDeclaredAgeRange: { true },
            requestAgeRange: { .sharing(lowerBound: 18) }
        )
        _ = await AgeAssuranceClient.evaluate(
            isEligibleForAgeFeatures: { true },
            requiresDeclaredAgeRange: { true },
            requestAgeRange: { .declinedSharing }
        )
        _ = await AgeAssuranceClient.noop.check()

        let afterKeys = Set((defaults.persistentDomain(forName: suiteName) ?? [:]).keys)
        #expect(afterKeys == beforeKeys)
        #expect(afterKeys.isEmpty)
    }
}
