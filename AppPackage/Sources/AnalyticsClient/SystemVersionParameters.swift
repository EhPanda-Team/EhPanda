import Foundation

/// The four operating-system-version parameters the install signal carries under Minimal, spelled and
/// valued the way TelemetryDeck SwiftSDK 3.0.1 spells and values the two `TelemetryDeck.Device.*` names
/// on its own events, with the two legacy flat names the earlier SDK also sent, so the dashboard's
/// version charts count the Minimal install with every other signal.
///
/// The SDK's device processor belongs to a running SDK, which may not start under Minimal. So the logic
/// is repeated here: `Processors/DeviceProcessor.swift` renders `systemMajorVersion` as
/// `"\(operatingSystem) \(major)"` and `systemMajorMinorVersion` as `"\(operatingSystem) \(major).\(minor)"`,
/// both from `ProcessInfo.operatingSystemVersion`; this type names the platform `iOS`, `macCatalyst` under
/// Catalyst and `isiOSAppOnMac` when `ProcessInfo.isiOSAppOnMac`.
/// `SystemVersionParametersTests` pins the result equal to the SDK's own on the running system.
/// An SDK upgrade must re-read that file (Pitfall P-12).
///
/// Only the platform and the major and minor version: no patch version, model, locale, region or
/// anything else about the device.
enum SystemVersionParameters {
    /// Both spellings the SDK sends: the legacy flat names and the `TelemetryDeck.Device.*` names.
    static let keys: Set<String> = [
        "majorMinorSystemVersion",
        "majorSystemVersion",
        "TelemetryDeck.Device.systemMajorMinorVersion",
        "TelemetryDeck.Device.systemMajorVersion"
    ]

    /// The parameters for the running system.
    static let current: @Sendable () -> [String: String] = {
        parameters(platform: platform, version: ProcessInfo.processInfo.operatingSystemVersion)
    }

    /// The parameters for a platform name and a system version, as the SDK renders them: `iOS 27.2`
    /// for the major and minor version, `iOS 27` for the major version alone.
    static func parameters(platform: String, version: OperatingSystemVersion) -> [String: String] {
        let majorMinor = "\(platform) \(version.majorVersion).\(version.minorVersion)"
        let major = "\(platform) \(version.majorVersion)"
        return [
            "majorMinorSystemVersion": majorMinor,
            "majorSystemVersion": major,
            "TelemetryDeck.Device.systemMajorMinorVersion": majorMinor,
            "TelemetryDeck.Device.systemMajorVersion": major
        ]
    }

    /// The SDK's platform name for the active OS: `macCatalyst`, `macOS`, and `isiOSAppOnMac` are told apart
    /// from `iOS`, as the SDK does.
    static var platform: String {
        #if targetEnvironment(macCatalyst)
        "macCatalyst"
        #elseif os(macOS)
        "macOS"
        #else
        ProcessInfo.processInfo.isiOSAppOnMac ? "isiOSAppOnMac" : "iOS"
        #endif
    }
}
