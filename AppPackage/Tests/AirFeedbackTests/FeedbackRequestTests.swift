import AirFeedback
import Foundation
import Testing

struct FeedbackRequestTests {
    private static let appKey = "request-test-key"
    private static let note = "  It stopped \u{1F600}\non the second page.\n\nTwice.  "
    private static let details = DiagnosticDetails(
        appVersion: "3.1.4", appBuild: "159", deviceModel: "iPhone18,1", osVersion: "iOS 27.3", locale: "ja_JP"
    )
    private static let detailFields = [
        "appVersion": details.appVersion,
        "appBuild": details.appBuild,
        "deviceModel": details.deviceModel,
        "osVersion": details.osVersion,
        "locale": details.locale
    ]

    private static func fixedHeaders(port: UInt16) -> [String: String] {
        let headers = [
            "Accept": "*/*",
            "Accept-Encoding": "gzip, deflate",
            "Accept-Language": "en",
            "Authorization": "Bearer \(appKey)",
            "Cache-Control": "no-cache",
            "Connection": "keep-alive",
            "Content-Type": "application/json",
            "Host": "localhost:\(port)",
            "User-Agent": "EhPanda"
        ]
        return Dictionary(uniqueKeysWithValues: headers.map({ ($0.key.lowercased(), $0.value) }))
    }

    private static func received(
        _ reports: [FeedbackReport]
    ) async throws -> (requests: [LoopbackServer.Request], port: UInt16) {
        let server = try await LoopbackServer(answer: { _ in
            LoopbackServer.Answer(status: 200, headers: ["Set-Cookie": "visitor=abc123; Path=/; Max-Age=3600"])
        })
        defer { server.stop() }
        let endpoint = URL(string: server.url("/v1/ingest/feedback"))
        let sender = try #require(FeedbackSender(appKey: appKey, endpoint: endpoint, userAgent: "EhPanda"))
        for report in reports {
            try await sender.send(report)
        }
        try #require(server.requests.count == reports.count)
        return (server.requests, server.port)
    }

    private static func fields(of request: LoopbackServer.Request) throws -> [String: NSObject] {
        let object = try JSONSerialization.jsonObject(with: request.body)
        return try #require(object as? [String: NSObject])
    }

    private static func body(_ message: String, adding details: [String: String] = [:]) -> [String: NSObject] {
        var fields: [String: NSObject] = ["message": message as NSString, "images": NSArray()]
        for (name, value) in details {
            fields[name] = value as NSString
        }
        return fields
    }

    @Test
    func topicsAndANoteArriveAsChosenAndAsTyped() async throws {
        let report = FeedbackReport(topics: ["App Crashed", "Action Failed"], message: Self.note)
        let request = try #require(try await Self.received([report]).requests.first)
        #expect(request.method == "POST")
        #expect(request.path == "/v1/ingest/feedback")
        let expected = Self.body("Topics: App Crashed, Action Failed\n\n" + Self.note)
        #expect(try Self.fields(of: request) == expected)
    }

    @Test(arguments: [
        (FeedbackReport(topics: ["App Crashed"], message: ""), "Topics: App Crashed"),
        (FeedbackReport(message: note), note)
    ])
    func topicsAloneAndANoteAloneArriveAsSuch(report: FeedbackReport, message: String) async throws {
        let request = try #require(try await Self.received([report]).requests.first)
        #expect(try Self.fields(of: request) == Self.body(message))
    }

    @Test
    func chosenDetailsAddExactlyTheFiveFields() async throws {
        let report = FeedbackReport(message: Self.note, details: Self.details)
        let request = try #require(try await Self.received([report]).requests.first)
        #expect(try Self.fields(of: request) == Self.body(Self.note, adding: Self.detailFields))
    }

    @Test(arguments: [Self.details, nil])
    func aRequestHoldsNoHeaderButTheListedOnes(details: DiagnosticDetails?) async throws {
        let report = FeedbackReport(message: Self.note, details: details)
        let answered = try await Self.received([report, report])
        for request in answered.requests {
            var expected = Self.fixedHeaders(port: answered.port)
            expected["content-length"] = String(request.body.count)
            #expect(request.headers == expected)
        }
    }

    @Test
    func twoReportsShareNothingButFixedValuesAndTheChosenDetails() async throws {
        let answered = try await Self.received([
            FeedbackReport(topics: ["App Crashed"], message: "first", details: Self.details),
            FeedbackReport(topics: ["Feature Idea"], message: "the second one", details: Self.details)
        ])
        let first = try #require(answered.requests.first)
        let second = try #require(answered.requests.last)
        let sharedHeaders = first.headers.filter({ second.headers[$0.key] == $0.value })
        #expect(sharedHeaders == Self.fixedHeaders(port: answered.port))
        let secondFields = try Self.fields(of: second)
        let sharedFields = try Self.fields(of: first).filter({ secondFields[$0.key] == $0.value })
        var expectedFields = Self.detailFields.mapValues({ $0 as NSString as NSObject })
        expectedFields["images"] = NSArray()
        #expect(sharedFields == expectedFields)
    }
}
