import AirFeedback
import Foundation
import Testing

struct AirCrashReportRefusalTests {
    private static func refusal(code: String) throws -> AirCrashReportRefusal {
        let body = try JSONSerialization.data(withJSONObject: ["error": true, "code": code, "reason": "Refused."])
        return AirCrashReportRefusal(status: 400, body: body)
    }

    @Test(arguments: ["bundle_mismatch", "e", "http_413", String(repeating: "c", count: 64)])
    func keepsAShortLowercaseIdentifier(_ code: String) throws {
        #expect(try Self.refusal(code: code).code == code)
    }

    @Test(arguments: [
        "", "Bundle_mismatch", "bundle mismatch", "bundle_mismatch\n", String(repeating: "c", count: 65),
        "/var/mobile/Documents/Download/[1234567_abcdef0123] Invented Title/1.jpg"
    ])
    func leavesOutACodeThatCouldQuoteTheReport(_ code: String) throws {
        let refusal = try Self.refusal(code: code)

        #expect(refusal.code == nil)
        #expect(refusal.status == 400)
    }

    @Test(arguments: ["", "Bad Request", "[]", #"{"reason":"Refused."}"#, #"{"code":400}"#])
    func anAnswerWithoutACodeKeepsItsStatus(_ body: String) {
        let refusal = AirCrashReportRefusal(status: 404, body: Data(body.utf8))

        #expect(refusal.status == 404)
        #expect(refusal.code == nil)
    }
}
