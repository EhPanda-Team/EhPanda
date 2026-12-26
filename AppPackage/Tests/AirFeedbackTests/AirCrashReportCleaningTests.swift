@testable import AirFeedback
import Foundation
import Testing

struct AirCrashReportCleaningTests {
    private static func exception(redactingText: @escaping @Sendable (String) -> String) throws -> [String: Any] {
        let crash = CrashFixtures.crash(
            try CrashFixtures.stack("crashed-second"),
            name: "secret name",
            message: String(repeating: "secret ", count: 200) + "message",
            terminationReason: "secret reason"
        )
        let body = try #require(CrashFixtures.bodies(of: [crash], redactingText: redactingText).first)
        let report = try #require(JSONSerialization.jsonObject(with: body.json) as? [String: Any])
        return try #require(report["exception"] as? [String: Any])
    }

    @Test
    func theGivenFunctionCleansTheNameTheMessageAndTheTerminationReasonBeforeTheyAreCut() throws {
        let exception = try Self.exception(redactingText: { $0.replacingOccurrences(of: "secret ", with: "") })
        #expect(exception["name"] as? String == "name")
        #expect(exception["message"] as? String == "message")
        #expect(exception["terminationReason"] as? String == "reason")
    }

    @Test
    func aTextCleanedAwayIsNull() throws {
        let exception = try Self.exception(redactingText: { _ in "" })
        #expect(exception["name"] is NSNull)
        #expect(exception["message"] is NSNull)
        #expect(exception["terminationReason"] is NSNull)
    }

    @Test
    func theGivenBundleIDIsReported() throws {
        let bodies = AirCrashReports.bodies(
            of: [CrashFixtures.crash(try CrashFixtures.stack("crashed-second"))],
            installID: "install-0001",
            settings: AirCrashReportSettings(
                appKey: nil,
                endpoint: nil,
                userAgent: "Example",
                bundleID: "example.fixed",
                redactingText: { $0 },
                reportingRefusal: { _ in }
            )
        )
        let body = try #require(bodies.first)
        let report = try #require(try JSONSerialization.jsonObject(with: body.json) as? [String: Any])
        #expect((report["app"] as? [String: Any])?["bundleID"] as? String == "example.fixed")
    }
}
