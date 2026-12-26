@testable import AirFeedback
import Foundation
import Testing

enum CrashFixtures {
    private struct Frame: Decodable {
        let image: String
        let uuid: UUID
        let offset: UInt64
    }

    private struct Thread: Decodable {
        let crashed: Bool
        let frames: [Frame]
    }

    static var folder: URL {
        get throws {
            try #require(Bundle.module.url(forResource: "Fixtures", withExtension: nil))
        }
    }

    static func stack(_ name: String) throws -> [AirCrashReports.StackThread] {
        let data = try Data(contentsOf: folder.appending(path: "stacks/\(name).json"))
        return try JSONDecoder().decode([Thread].self, from: data).map({ thread in
            AirCrashReports.StackThread(
                crashed: thread.crashed,
                frames: thread.frames.map({
                    AirCrashReports.StackFrame(image: $0.image, uuid: $0.uuid, offset: $0.offset)
                })
            )
        })
    }

    static func crash(
        _ threads: [AirCrashReports.StackThread],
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
            threads: threads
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
                redactingText: redactingText,
                reportingRefusal: { _ in }
            )
        )
    }
}
