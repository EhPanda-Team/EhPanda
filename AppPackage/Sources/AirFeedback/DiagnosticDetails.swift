import Darwin
public import Foundation

public nonisolated struct DiagnosticDetails: Equatable, Sendable {
    public let appVersion: String
    public let appBuild: String
    public let deviceModel: String
    public let osVersion: String
    public let locale: String

    public init(appVersion: String, appBuild: String, deviceModel: String, osVersion: String, locale: String) {
        self.appVersion = appVersion
        self.appBuild = appBuild
        self.deviceModel = deviceModel
        self.osVersion = osVersion
        self.locale = locale
    }

    public static func current(bundle: Bundle = .main) -> Self {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let patch = version.patchVersion == 0 ? "" : ".\(version.patchVersion)"
        return Self(
            appVersion: bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
            appBuild: bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "",
            deviceModel: deviceModel(),
            osVersion: "\(systemName()) \(version.majorVersion).\(version.minorVersion)\(patch)",
            locale: Locale.current.identifier
        )
    }

    private static func systemName() -> String {
        #if os(macOS)
        return "macOS"
        #elseif os(visionOS)
        return "visionOS"
        #else
        let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"]
        return (simulated ?? deviceModel()).hasPrefix("iPhone") ? "iOS" : "iPadOS"
        #endif
    }

    private static func deviceModel() -> String {
        #if os(macOS)
        let name = "hw.model"
        #else
        let name = "hw.machine"
        #endif
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return "" }
        var bytes = [UInt8](repeating: 0, count: size)
        guard sysctlbyname(name, &bytes, &size, nil, 0) == 0 else { return "" }
        return String(bytes: bytes.prefix(while: { $0 != 0 }), encoding: .utf8) ?? ""
    }
}
