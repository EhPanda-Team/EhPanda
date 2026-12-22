import AirFeedback
import Foundation
import Testing

struct FeedbackSenderTests {
    @Test
    func topicsOnlyWithEmptyMessageSendsTopicsLineAlone() async throws {
        let report = FeedbackReport(topics: ["App Crashed"], message: "", details: nil)
        let (_, body) = try await SenderProbe.sent(report, slug: "topics-only-empty")
        let sentMessage = try #require(body["message"] as? String)
        #expect(sentMessage == "Topics: App Crashed")
        #expect(report.composedMessage == sentMessage)
    }

    @Test
    func topicsOnlyWithWhitespaceMessageSendsTopicsLineAlone() async throws {
        let report = FeedbackReport(topics: ["App Crashed"], message: " \n ", details: nil)
        let (_, body) = try await SenderProbe.sent(report, slug: "topics-only-blank")
        let sentMessage = try #require(body["message"] as? String)
        #expect(sentMessage == "Topics: App Crashed")
        #expect(report.composedMessage == sentMessage)
    }

    @Test
    func wordsOnlyKeepsSpacesAndLineBreakUnchanged() async throws {
        let report = FeedbackReport(topics: [], message: " It stopped.\nTwice. ", details: nil)
        let (_, body) = try await SenderProbe.sent(report, slug: "words-only")
        let sentMessage = try #require(body["message"] as? String)
        #expect(sentMessage == " It stopped.\nTwice. ")
        #expect(report.composedMessage == sentMessage)
    }

    @Test
    func topicsAndWordsUsePinnedFormat() async throws {
        let report = FeedbackReport(
            topics: ["App Crashed", "Action Failed"],
            message: "It stopped.\nTwice.",
            details: nil
        )
        let (_, body) = try await SenderProbe.sent(report, slug: "topics-and-words")
        let sentMessage = try #require(body["message"] as? String)
        #expect(sentMessage == "Topics: App Crashed, Action Failed\n\nIt stopped.\nTwice.")
        #expect(report.composedMessage == sentMessage)
    }

    @Test
    func topicOrderAndRepeatsArePreservedAsGiven() async throws {
        let report = FeedbackReport(
            topics: ["Something Else", "App Crashed", "Something Else"],
            message: "w",
            details: nil
        )
        let (_, body) = try await SenderProbe.sent(report, slug: "topic-order")
        let sentMessage = try #require(body["message"] as? String)
        #expect(sentMessage == "Topics: Something Else, App Crashed, Something Else\n\nw")
        #expect(report.composedMessage == sentMessage)
    }

    @Test
    func typewriterAndTypographicApostrophesPassThroughUnchanged() async throws {
        let asciiTopic = "Can\u{0027}t Connect"
        let asciiReport = FeedbackReport(topics: [asciiTopic], message: "", details: nil)
        let (_, asciiBody) = try await SenderProbe.sent(asciiReport, slug: "apostrophe-ascii")
        #expect(asciiBody["message"] as? String == "Topics: \(asciiTopic)")

        let curlyTopic = "Can\u{2019}t Connect"
        let curlyReport = FeedbackReport(topics: [curlyTopic], message: "", details: nil)
        let (_, curlyBody) = try await SenderProbe.sent(curlyReport, slug: "apostrophe-curly")
        #expect(curlyBody["message"] as? String == "Topics: \(curlyTopic)")
    }

    @Test
    func emptyAndWhitespaceOnlyTopicsAreOmitted() async throws {
        let mixed = FeedbackReport(
            topics: ["", "Info Looks Wrong", "  "],
            message: "w",
            details: nil
        )
        let (_, mixedBody) = try await SenderProbe.sent(mixed, slug: "empty-topics-mixed")
        #expect(mixedBody["message"] as? String == "Topics: Info Looks Wrong\n\nw")

        let onlyEmpty = FeedbackReport(topics: [""], message: "w", details: nil)
        let (_, emptyBody) = try await SenderProbe.sent(onlyEmpty, slug: "empty-topic-only")
        #expect(emptyBody["message"] as? String == "w")

        let onlySpaces = FeedbackReport(topics: [" "], message: "w", details: nil)
        let (_, spacesBody) = try await SenderProbe.sent(onlySpaces, slug: "space-topic-only")
        #expect(spacesBody["message"] as? String == "w")
    }

    @Test
    func composedLimitCountsUTF16CodeUnitsAndRefusesBeforeSending() async throws {
        #expect(FeedbackReport.messageLimit == 4000)

        let exactWords = String(repeating: "a", count: 3979)
        let exactReport = FeedbackReport(topics: ["App Crashed"], message: exactWords, details: nil)
        #expect(exactReport.composedMessage.utf16.count == 4000)
        let (_, exactBody) = try await SenderProbe.sent(exactReport, slug: "limit-exact-topics")
        #expect(exactBody["message"] as? String == exactReport.composedMessage)

        let overWords = String(repeating: "a", count: 3980)
        let overReport = FeedbackReport(topics: ["App Crashed"], message: overWords, details: nil)
        #expect(overReport.composedMessage.utf16.count == 4001)
        let overEndpoint = try SenderProbe.makeEndpoint("limit-over-topics")
        CapturingURLProtocol.register(
            url: overEndpoint,
            answer: .http(statusCode: 200, body: Data("{}".utf8))
        )
        defer { CapturingURLProtocol.clear(url: overEndpoint) }
        let overSender = try SenderProbe.makeSender(to: overEndpoint)
        await #expect(throws: FeedbackFailure.messageTooLong(length: 4001)) {
            try await overSender.send(overReport)
        }
        #expect(CapturingURLProtocol.capturedRequests(for: overEndpoint).isEmpty)

        let exactEmoji = String(repeating: "\u{1F600}", count: 2000)
        let exactEmojiReport = FeedbackReport(topics: [], message: exactEmoji, details: nil)
        #expect(exactEmojiReport.composedMessage.utf16.count == 4000)
        let (_, emojiBody) = try await SenderProbe.sent(exactEmojiReport, slug: "limit-exact-emoji")
        #expect(emojiBody["message"] as? String == exactEmojiReport.composedMessage)

        let overEmoji = String(repeating: "\u{1F600}", count: 2001)
        let overEmojiReport = FeedbackReport(topics: [], message: overEmoji, details: nil)
        #expect(overEmojiReport.composedMessage.utf16.count == 4002)
        let emojiOverEndpoint = try SenderProbe.makeEndpoint("limit-over-emoji")
        CapturingURLProtocol.register(
            url: emojiOverEndpoint,
            answer: .http(statusCode: 200, body: Data("{}".utf8))
        )
        defer { CapturingURLProtocol.clear(url: emojiOverEndpoint) }
        let emojiOverSender = try SenderProbe.makeSender(to: emojiOverEndpoint)
        await #expect(throws: FeedbackFailure.messageTooLong(length: 4002)) {
            try await emojiOverSender.send(overEmojiReport)
        }
        #expect(CapturingURLProtocol.capturedRequests(for: emojiOverEndpoint).isEmpty)
    }

    @Test
    @MainActor
    func nilDetailsOmitsAllDeviceFieldsWithAndWithoutTopics() async throws {
        let current = DiagnosticDetails.current()
        let forbiddenValues = [current.deviceModel, current.osVersion, current.locale]
            .filter({ !$0.isEmpty })

        let cases: [(slug: String, topics: [String])] = [
            ("nil-details-with-topic", ["Feature Idea"]),
            ("nil-details-no-topic", [])
        ]

        for entry in cases {
            let report = FeedbackReport(topics: entry.topics, message: "just my note", details: nil)
            let (request, body) = try await SenderProbe.sent(report, slug: entry.slug)
            #expect(Set(body.keys) == ["message", "images"])

            let bodyText = String(bytes: request.body, encoding: .utf8) ?? ""
            for forbidden in forbiddenValues {
                #expect(!bodyText.contains(forbidden))
                for (name, value) in request.headers {
                    #expect(!name.contains(forbidden))
                    #expect(!value.contains(forbidden))
                }
            }
        }
    }

    @Test
    @MainActor
    func jsonKeysWithTopicsStayAmongTheKnownKeys() async throws {
        let withDetails = FeedbackReport(
            topics: ["App Crashed", "Action Failed"],
            message: "with details",
            details: DiagnosticDetails.current()
        )
        let (_, detailsBody) = try await SenderProbe.sent(withDetails, slug: "keys-with-details")
        #expect(Set(detailsBody.keys).isSubset(of: SenderProbe.expectedBodyKeys))
        #expect(detailsBody["topics"] == nil)

        let withoutDetails = FeedbackReport(
            topics: ["Feature Idea"],
            message: "without details",
            details: nil
        )
        let (_, noDetailsBody) = try await SenderProbe.sent(
            withoutDetails,
            slug: "keys-without-details"
        )
        #expect(Set(noDetailsBody.keys).isSubset(of: SenderProbe.expectedBodyKeys))
        #expect(noDetailsBody["topics"] == nil)
    }

    @Test
    func everyReportCarriesAnEmptyListOfImages() async throws {
        let report = FeedbackReport(message: "w")
        let (_, body) = try await SenderProbe.sent(report, slug: "no-images")
        #expect((body["images"] as? [Any])?.isEmpty == true)
    }

    @Test
    func aMissingKeyOrAMissingEndpointGivesNoSender() throws {
        let endpoint = try SenderProbe.makeEndpoint("off")
        #expect(FeedbackSender(appKey: nil, endpoint: endpoint, userAgent: "Example") == nil)
        #expect(FeedbackSender(appKey: "", endpoint: endpoint, userAgent: "Example") == nil)
        #expect(FeedbackSender(appKey: "key", endpoint: nil, userAgent: "Example") == nil)
    }
}
