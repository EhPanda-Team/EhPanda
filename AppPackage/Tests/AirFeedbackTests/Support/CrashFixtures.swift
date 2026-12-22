@testable import AirFeedback
import Foundation
import Testing

enum CrashFixtures {
    static var folder: URL {
        get throws {
            try #require(Bundle.module.url(forResource: "Fixtures", withExtension: nil))
        }
    }

    static func tree(_ name: String) throws -> Data {
        try Data(contentsOf: folder.appending(path: "trees/\(name).json"))
    }

    static func crash(
        _ callStackTree: Data,
        name: String? = nil,
        message: String? = nil,
        terminationReason: String? = nil,
        osVersion: String = "iPhone OS 26.1 (23B85)",
        deviceModel: String = "iPhone18,1"
    ) -> AirCrashReports.Crash {
        AirCrashReports.Crash(
            occurrenceDate: Date(timeIntervalSince1970: 1_700_000_000),
            appVersion: "1.2.3",
            appBuild: "45",
            deviceModel: deviceModel,
            osVersion: osVersion,
            architecture: "arm64e",
            exceptionType: 1,
            exceptionCode: 2,
            signal: 11,
            exceptionName: name,
            exceptionMessage: message,
            terminationReason: terminationReason,
            threads: AirCallStackScanner.threads(in: callStackTree) ?? []
        )
    }

    static func bodies(
        of crashes: [AirCrashReports.Crash], redactingText: @escaping @Sendable (String) -> String = { $0 }
    ) -> [AirCrashReports.Body] {
        AirCrashReports.bodies(
            of: crashes,
            installID: "install-0001",
            settings: AirCrashReportSettings(
                appKey: nil,
                endpoint: nil,
                userAgent: "Example",
                bundleID: Bundle.main.bundleIdentifier ?? "",
                redactingText: redactingText
            )
        )
    }
}
