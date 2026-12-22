import AirFeedback
import Foundation
import Testing

struct FeedbackSenderReplyTests {
    @Test
    @MainActor
    func aNoteWithDetailsArrivesWithEveryField() async throws {
        let input = SenderProbe.makeTextOnlyInput()
        try await SenderProbe.expectMatch(input, slug: "input-text-only")
    }

    @Test
    @MainActor
    func reply200Succeeds() async throws {
        let endpoint = try SenderProbe.makeEndpoint("reply-200")
        let reply = try #require(SenderProbe.allReplies.first(where: { $0.statusCode == 200 }))
        CapturingURLProtocol.register(
            url: endpoint,
            answer: .http(statusCode: reply.statusCode, body: reply.body)
        )
        defer { CapturingURLProtocol.clear(url: endpoint) }

        let sender = try SenderProbe.makeSender(to: endpoint)
        try await sender.send(
            FeedbackReport(
                topics: [],
                message: "reply-200",
                details: DiagnosticDetails.current()
            )
        )
        #expect(CapturingURLProtocol.capturedRequests(for: endpoint).count == 1)
    }

    @Test
    @MainActor
    func reply202Succeeds() async throws {
        let endpoint = try SenderProbe.makeEndpoint("reply-202")
        let reply = try #require(SenderProbe.allReplies.first(where: { $0.statusCode == 202 }))
        CapturingURLProtocol.register(
            url: endpoint,
            answer: .http(statusCode: reply.statusCode, body: reply.body)
        )
        defer { CapturingURLProtocol.clear(url: endpoint) }

        let sender = try SenderProbe.makeSender(to: endpoint)
        try await sender.send(
            FeedbackReport(
                topics: [],
                message: "reply-202",
                details: DiagnosticDetails.current()
            )
        )
        #expect(CapturingURLProtocol.capturedRequests(for: endpoint).count == 1)
    }

    @Test
    @MainActor
    func reply400ThrowsRefused400() async throws {
        let endpoint = try SenderProbe.makeEndpoint("reply-400")
        let reply = try #require(SenderProbe.allReplies.first(where: { $0.statusCode == 400 }))
        CapturingURLProtocol.register(
            url: endpoint,
            answer: .http(statusCode: reply.statusCode, body: reply.body)
        )
        defer { CapturingURLProtocol.clear(url: endpoint) }

        let sender = try SenderProbe.makeSender(to: endpoint)
        await #expect(throws: FeedbackFailure.refused(status: 400)) {
            try await sender.send(
                FeedbackReport(
                    topics: [],
                    message: "reply-400",
                    details: DiagnosticDetails.current()
                )
            )
        }
    }

    @Test
    @MainActor
    func reply500ThrowsRefused500() async throws {
        let endpoint = try SenderProbe.makeEndpoint("reply-500")
        let reply = try #require(SenderProbe.allReplies.first(where: { $0.statusCode == 500 }))
        CapturingURLProtocol.register(
            url: endpoint,
            answer: .http(statusCode: reply.statusCode, body: reply.body)
        )
        defer { CapturingURLProtocol.clear(url: endpoint) }

        let sender = try SenderProbe.makeSender(to: endpoint)
        await #expect(throws: FeedbackFailure.refused(status: 500)) {
            try await sender.send(
                FeedbackReport(
                    topics: [],
                    message: "reply-500",
                    details: DiagnosticDetails.current()
                )
            )
        }
    }

    @Test
    @MainActor
    func transportErrorThrowsTransport() async throws {
        let endpoint = try SenderProbe.makeEndpoint("reply-transport")
        CapturingURLProtocol.register(url: endpoint, answer: .failure(.timedOut))
        defer { CapturingURLProtocol.clear(url: endpoint) }

        let sender = try SenderProbe.makeSender(to: endpoint)
        await #expect(throws: FeedbackFailure.transport) {
            try await sender.send(
                FeedbackReport(
                    topics: [],
                    message: "reply-transport",
                    details: DiagnosticDetails.current()
                )
            )
        }
    }

    @Test
    @MainActor
    func nonHTTPResponseThrowsNoHTTPAnswer() async throws {
        let endpoint = try SenderProbe.makeEndpoint("reply-non-http")
        CapturingURLProtocol.register(url: endpoint, answer: .nonHTTP)
        defer { CapturingURLProtocol.clear(url: endpoint) }

        let sender = try SenderProbe.makeSender(to: endpoint)
        await #expect(throws: FeedbackFailure.noHTTPAnswer) {
            try await sender.send(
                FeedbackReport(
                    topics: [],
                    message: "reply-non-http",
                    details: DiagnosticDetails.current()
                )
            )
        }
    }
}
