@testable import AnalyticsClient
import Foundation
import Testing
import TestingSupport

// The install signal Minimal posts by hand carries the system version under the four names and in the
// format the SDK uses on its own events. The SDK's pipeline belongs to a running SDK, so the logic is
// repeated in `SystemVersionParameters` and pinned here against the SDK's public device processor, read on
// the same running system.
@Suite(.isolatedAppStorage)
struct SystemVersionParametersTests {
    @Test
    func theParametersEqualWhatTheSDKPutsUnderTheSameKeys() async {
        let sdk = await TelemetrySDK.sdkSystemVersionParameters()
        let sdkKeys = SystemVersionParameters.keys.filter({ $0.hasPrefix("TelemetryDeck.") })

        #expect(sdk.count == 2)
        #expect(Set(sdk.keys) == sdkKeys)
        #expect(SystemVersionParameters.current().filter({ sdkKeys.contains($0.key) }) == sdk)
    }

    @Test
    func theRunningSystemIsRenderedWithItsMajorAndMinorVersionOnly() {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let parameters = SystemVersionParameters.current()
        #if os(macOS)
        let platformName = "macOS"
        #else
        let platformName = "iOS"
        #endif

        #expect(
            parameters["majorMinorSystemVersion"]
                == "\(platformName) \(version.majorVersion).\(version.minorVersion)"
        )
        #expect(parameters["majorSystemVersion"] == "\(platformName) \(version.majorVersion)")
    }

    @Test(arguments: [
        VersionCase(platform: "iOS", version: [27, 2, 1], majorMinor: "iOS 27.2", major: "iOS 27"),
        VersionCase(platform: "iOS", version: [26, 0, 0], majorMinor: "iOS 26.0", major: "iOS 26"),
        VersionCase(
            platform: "macCatalyst", version: [27, 0, 3], majorMinor: "macCatalyst 27.0", major: "macCatalyst 27"
        )
    ])
    func theFormatIsPlatformThenVersionWithoutThePatch(version: VersionCase) {
        let parameters = SystemVersionParameters.parameters(
            platform: version.platform,
            version: OperatingSystemVersion(
                majorVersion: version.version[0], minorVersion: version.version[1], patchVersion: version.version[2]
            )
        )

        #expect(parameters == [
            "majorMinorSystemVersion": version.majorMinor,
            "majorSystemVersion": version.major,
            "TelemetryDeck.Device.systemMajorMinorVersion": version.majorMinor,
            "TelemetryDeck.Device.systemMajorVersion": version.major
        ])
    }
}

struct VersionCase: Sendable {
    let platform: String
    /// Major, minor and patch.
    let version: [Int]
    let majorMinor: String
    let major: String
}
