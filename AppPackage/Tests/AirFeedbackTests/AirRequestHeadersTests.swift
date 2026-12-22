@testable import AirFeedback
import Foundation
import Testing

struct AirRequestHeadersTests {
    private static let ownHeaders = [
        "accept-language": "en", "authorization": "Bearer test-key", "user-agent": "Example"
    ]
    private static let systemHeaderNames: Set<String> = [
        "accept", "accept-encoding", "cache-control", "connection", "content-length", "host"
    ]
    private static let uploadHeaderNames: Set<String> = ["upload-complete", "upload-draft-interop-version"]

    private static let details = DiagnosticDetails(
        appVersion: "1.2.3", appBuild: "45", deviceModel: "iPhone18,1", osVersion: "iOS 27.3", locale: "ja_JP"
    )

    private static func server() async throws -> LoopbackServer {
        try await LoopbackServer(answer: { _ in
            LoopbackServer.Answer(status: 200, headers: ["Set-Cookie": "visitor=abc123; Path=/; Max-Age=3600"])
        })
    }

    private static func expectOnlyFixedValues(
        in requests: [LoopbackServer.Request], count: Int, alsoAllowed: Set<String> = ["content-type"]
    ) {
        #expect(requests.count == count)
        for request in requests {
            for (name, value) in ownHeaders {
                #expect(request.headers[name] == value)
            }
            let known = systemHeaderNames.union(ownHeaders.keys).union(alsoAllowed)
            #expect(Set(request.headers.keys).subtracting(known).isEmpty)
        }
    }

    @Test(arguments: [Self.details, nil])
    func feedbackCarriesFixedHeadersWithAndWithoutDetails(details: DiagnosticDetails?) async throws {
        let server = try await Self.server()
        defer { server.stop() }
        let endpoint = URL(string: server.url("/v1/ingest/feedback"))
        let sender = try #require(FeedbackSender(appKey: "test-key", endpoint: endpoint, userAgent: "Example"))
        try await sender.send(FeedbackReport(message: "first", details: details))
        try await sender.send(FeedbackReport(message: "second", details: details))
        Self.expectOnlyFixedValues(in: server.requests, count: 2)
    }

    @Test
    func crashReportsCarryFixedHeadersAndNoCookieOfTheAnswerBefore() async throws {
        let store = ScratchStore()
        let server = try await Self.server()
        defer { server.stop() }
        let queue = AirCrashReports(
            settings: AirCrashReportSettings(
                appKey: "test-key",
                endpoint: URL(string: server.url("/v1/ingest/crashes")),
                userAgent: "Example",
                bundleID: "example.app",
                folder: store.folder,
                defaults: store.defaults,
                redactingText: { $0 }
            )
        )
        queue.enqueue(Data("{}".utf8), id: "one")
        queue.enqueue(Data("{}".utf8), id: "two")
        await queue.sendPass()
        Self.expectOnlyFixedValues(
            in: server.requests, count: 2, alsoAllowed: Self.uploadHeaderNames.union(["content-type"])
        )
        try store.remove()
    }

    @Test
    func theDeviceProofCarriesFixedHeadersAndNoCookieOfTheAnswerBefore() async throws {
        let server = try await Self.server()
        defer { server.stop() }
        let proof = try AirDeviceProofTests.proof(teamID: nil, endpoint: server.url("/v1/ingest/crashes"))
        let endpoint = proof.destination.endpoint
        #expect(try await proof.post(to: endpoint, body: nil).statusCode == 200)
        #expect(try await proof.post(to: endpoint, body: Data("{}".utf8)).statusCode == 200)
        Self.expectOnlyFixedValues(in: server.requests, count: 2)
    }

    @Test
    func onlyOneFileBuildsRequests() throws {
        let tests = URL(filePath: #filePath).deletingLastPathComponent().path(percentEncoded: false)
        let sources = URL(
            filePath: tests.replacing("/Tests/AirFeedbackTests", with: "/Sources/AirFeedback"),
            directoryHint: .isDirectory
        )
        let builders = try FileManager.default
            .contentsOfDirectory(at: sources, includingPropertiesForKeys: nil)
            .filter({ $0.pathExtension == "swift" })
            .filter({ try String(contentsOf: $0, encoding: .utf8).contains("URLRequest(") })
            .map(\.lastPathComponent)
        #expect(builders == ["AirRequest.swift"])
    }
}
