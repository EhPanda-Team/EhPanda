public import Foundation

/// An answer that refuses a crash report for good, so the queue drops the report.
///
/// It holds only the status and the inbox's own error code. The rest of the answer is free text that could
/// quote the report, so it is left out, and so is a code that is not a short lowercase identifier.
public nonisolated struct AirCrashReportRefusal: Equatable, Sendable {
    public let status: Int
    public let code: String?

    private struct Answer: Decodable {
        let code: String
    }

    public init(status: Int, body: Data) {
        self.status = status
        do {
            let code = try JSONDecoder().decode(Answer.self, from: body).code
            self.code = code.wholeMatch(of: /[a-z0-9_]{1,64}/) == nil ? nil : code
        } catch {
            code = nil
        }
    }
}
