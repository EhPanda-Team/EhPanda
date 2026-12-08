import Foundation

/// The four operating-system-version parameters the install signal carries under Minimal, spelled and
/// valued the way TelemetryDeck SwiftSDK 2.14.2 spells and values them on its own signals, so the
/// dashboard's version charts count the Minimal install with every other signal.
///
/// The SDK's helpers are internal, and its public `DefaultSignalPayload.parameters` builds the whole
/// device payload and starts the SDK's session bookkeeping, neither of which may happen under Minimal.
/// So the logic is repeated here: `Signals/Signal+Helpers.swift` lines 142 to 151 (`majorSystemVersion`
/// is `"\(platform) \(major)"`, `majorMinorSystemVersion` is `"\(platform) \(major).\(minor)"`, both from
/// `ProcessInfo.operatingSystemVersion`) and lines 257 to 277 (`platform`: `iOS`, `macCatalyst` under
/// Catalyst, `isiOSAppOnMac` when `ProcessInfo.isiOSAppOnMac`); the key names are in
/// `Signals/Signal.swift` lines 50, 51, 81 and 82.
/// `SystemVersionParametersTests` pins the result equal to the SDK's own payload on the running system.
/// An SDK upgrade must re-read those files (Pitfall P-12).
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

    /// The SDK's platform name for an iOS build: `macCatalyst` and `isiOSAppOnMac` are told apart from
    /// `iOS`, as the SDK does.
    static var platform: String {
        #if targetEnvironment(macCatalyst)
        "macCatalyst"
        #else
        ProcessInfo.processInfo.isiOSAppOnMac ? "isiOSAppOnMac" : "iOS"
        #endif
    }
}
