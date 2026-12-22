@testable import AppModels
import Foundation
import Testing

@Suite
struct AirFeedbackAccessTests {
    private static let inventedKey = "invented-app-key"

    @Test
    func aReleaseBuildWithAKeyGetsIt() {
        let appKey = AirFeedbackAccess.appKey(infoValue: Self.inventedKey, isDebugBuild: false, processEnvironment: [:])

        #expect(appKey == Self.inventedKey)
    }

    @Test(arguments: [nil, ""] as [String?])
    func aBuildWithoutAKeyGetsNone(infoValue: String?) {
        let appKey = AirFeedbackAccess.appKey(infoValue: infoValue, isDebugBuild: false, processEnvironment: [:])

        #expect(appKey == nil)
    }

    @Test
    func aDebugBuildWithAKeyGetsNone() {
        let appKey = AirFeedbackAccess.appKey(infoValue: Self.inventedKey, isDebugBuild: true, processEnvironment: [:])

        #expect(appKey == nil)
    }

    @Test
    func aProcessHostedByXCTestGetsNone() {
        let appKey = AirFeedbackAccess.appKey(
            infoValue: Self.inventedKey,
            isDebugBuild: false,
            processEnvironment: ["XCTestConfigurationFilePath": "invented.xctestconfiguration"]
        )

        #expect(appKey == nil)
    }

    @Test
    func theTestHostGetsNoKey() {
        #expect(AirFeedbackAccess.appKey == nil)
        #expect(AppInfo.airFeedbackAppKey == nil)
    }

    @Test
    func theFeedbackAddressIsTheInboxOverHTTPS() {
        #expect(AirFeedbackAccess.feedbackEndpoint?.scheme == "https")
        #expect(AirFeedbackAccess.feedbackEndpoint?.absoluteString == "https://apps.air.build/v1/ingest/feedback")
    }

    @Test
    func theCrashAddressIsTheInboxOverHTTPS() {
        #expect(AirFeedbackAccess.crashEndpoint?.scheme == "https")
        #expect(AirFeedbackAccess.crashEndpoint?.absoluteString == "https://apps.air.build/v1/ingest/crashes")
    }

    @Test
    func theUserAgentSentWithRequestsIsTheAppName() {
        let userAgent: StaticString = AirFeedbackAccess.userAgent

        #expect(userAgent.description == "EhPanda")
    }
}
