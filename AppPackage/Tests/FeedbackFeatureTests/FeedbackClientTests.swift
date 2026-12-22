import AirFeedback
import ComposableArchitecture
import DownloadClient
@testable import FeedbackFeature
import Foundation
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct FeedbackClientTests {
    private static let note = "  It stopped \u{1F600}\non the second page.\n\nTwice.  "
    private static let details = DiagnosticDetails(
        appVersion: "3.1.4", appBuild: "159", deviceModel: "iPhone18,1", osVersion: "iOS 27.3", locale: "ja_JP"
    )

    @Test(arguments: [nil, ""])
    func aBuildWithoutAKeyCannotSendAndMakesNoRequest(appKey: String?) async throws {
        let harness = try Harness(appKey: appKey)
        try #require(!harness.client.isAvailable())

        await #expect(throws: FeedbackSendFailure.notDelivered) {
            try await harness.client.send(Self.draft())
        }
        #expect(harness.events.value.isEmpty)
    }

    @Test
    func theLiveValueUnderTheTestHostCannotSend() async throws {
        let client = FeedbackClientKey.liveValue
        try #require(!client.isAvailable())

        await #expect(throws: FeedbackSendFailure.notDelivered) {
            try await client.send(Self.draft())
        }
    }

    @Test
    func aBuildWithAKeyCanSendAndShowsTheDetailsOfThisDevice() throws {
        let harness = try Harness()

        #expect(harness.client.isAvailable())
        #expect(harness.client.details() == DiagnosticDetails.current())
    }

    @Test
    func readingTheDetailsStartsTheConnectionMonitor() throws {
        let harness = try Harness()

        _ = harness.client.details()

        #expect(harness.events.value == [.probe])
    }

    @Test
    func theTopicsArriveUnderTheirEnglishNamesAndTheNoteAsTyped() async throws {
        let harness = try Harness()

        try await harness.client.send(Self.draft(topics: FeedbackTopic.allCases))

        let request = try #require(harness.requests.value.first)
        let topics = "Topics: App Crashed, Something Didn’t Work, Connection or Loading Issue, "
            + "Wrong Information, Idea or Suggestion, Other"
        #expect(request.method == "POST")
        #expect(request.url == harness.endpoint)
        #expect(try request.fields() == Self.fields(message: topics + "\n\n" + Self.note))
        #expect(request.headers["User-Agent"] == "EhPanda")
        #expect(request.headers["Authorization"] == "Bearer client-test-key")
        #expect(harness.events.value == [.probe, .request])
    }

    @Test
    func chosenDetailsArriveAsTheFourThingsShown() async throws {
        let harness = try Harness()

        try await harness.client.send(Self.draft(details: Self.details))

        let request = try #require(harness.requests.value.first)
        var expected = Self.fields(message: Self.note)
        expected["appVersion"] = "3.1.4" as NSString
        expected["appBuild"] = "159" as NSString
        expected["deviceModel"] = "iPhone18,1" as NSString
        expected["osVersion"] = "iOS 27.3" as NSString
        expected["locale"] = "ja_JP" as NSString
        #expect(try request.fields() == expected)
    }

    @Test(arguments: [URLError.Code.notConnectedToInternet, .timedOut, .networkConnectionLost])
    func aTransportFailureWithoutAConnectionAfterItIsOffline(code: URLError.Code) async throws {
        let harness = try Harness(answer: .failure(code), networks: [.wifi, .unsatisfied])

        await #expect(throws: FeedbackSendFailure.offline) {
            try await harness.client.send(Self.draft())
        }
        #expect(harness.events.value == [.probe, .request, .probe])
    }

    @Test(arguments: [DownloadNetworkKind.wifi, .cellular, .wired, .other, .unknown])
    func aTransportFailureWithAnyOtherAnswerOfTheMonitorIsNotDelivered(network: DownloadNetworkKind) async throws {
        let harness = try Harness(answer: .failure(.timedOut), networks: [.unsatisfied, network])

        await #expect(throws: FeedbackSendFailure.notDelivered) {
            try await harness.client.send(Self.draft())
        }
        #expect(harness.events.value == [.probe, .request, .probe])
    }

    @Test(arguments: [StubURLProtocol.Answer.notHTTP, .status(400), .status(500)])
    private func anAnswerThatDoesNotAcceptIsNotDelivered(answer: StubURLProtocol.Answer) async throws {
        let harness = try Harness(answer: answer, networks: [.unsatisfied])

        await #expect(throws: FeedbackSendFailure.notDelivered) {
            try await harness.client.send(Self.draft())
        }
        #expect(harness.events.value == [.probe, .request])
    }

    @Test
    func aTooLongMessageIsNotDeliveredAndNeverRequested() async throws {
        let harness = try Harness(networks: [.unsatisfied])
        let note = String(repeating: "a", count: FeedbackReport.messageLimit + 1)

        await #expect(throws: FeedbackSendFailure.notDelivered) {
            try await harness.client.send(FeedbackDraft(topics: [], note: note, details: nil))
        }
        #expect(harness.events.value == [.probe])
    }

    @Test
    func theModuleImportsNeitherAnalyticsNorALogger() throws {
        let module = URL(filePath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "Sources/FeedbackFeature")
        let enumerator = try #require(FileManager.default.enumerator(at: module, includingPropertiesForKeys: nil))
        let files = enumerator
            .compactMap({ $0 as? URL })
            .filter({ $0.pathExtension == "swift" })
        let names = Set(files.map(\.lastPathComponent))
        try #require(names.isSuperset(of: ["FeedbackClient+Live.swift", "FeedbackReducer.swift"]))

        let forbidden = #/(?m)^[^/\n]*\bimport\s+(?:\w+\s+)?(?:AnalyticsClient|OSLogExt|OSLog|os)(?!\w)/#
        for file in files {
            let source = try String(contentsOf: file, encoding: .utf8)
            #expect(source.firstMatch(of: forbidden) == nil, "\(file.lastPathComponent)")
        }
    }

    private static func draft(topics: [FeedbackTopic] = [], details: DiagnosticDetails? = nil) -> FeedbackDraft {
        FeedbackDraft(topics: topics, note: note, details: details)
    }

    private static func fields(message: String) -> [String: NSObject] {
        ["message": message as NSString, "images": NSArray()]
    }
}

private enum Event: Equatable, Sendable {
    case probe
    case request
}

private struct Harness {
    let events = LockIsolated<[Event]>([])
    let requests = LockIsolated<[StubURLProtocol.Request]>([])
    let endpoint: URL
    let client: FeedbackClient

    init(
        answer: StubURLProtocol.Answer = .status(200),
        networks: [DownloadNetworkKind] = [.wifi],
        appKey: String? = "client-test-key"
    ) throws {
        endpoint = try #require(URL(string: "https://feedback.invalid/\(UUID().uuidString)"))
        StubURLProtocol.stubs.withValue({ [endpoint, events, requests] in
            $0[endpoint] = StubURLProtocol.Stub(answer: answer, events: events, requests: requests)
        })
        let remaining = LockIsolated(networks)
        client = FeedbackClient.live(
            appKey: appKey,
            endpoint: endpoint,
            session: StubURLProtocol.makeSession(),
            probe: DownloadEnvironmentProbe(snapshot: { [events] in
                events.withValue({ $0.append(.probe) })
                let network = remaining.withValue({
                    $0.count > 1 ? $0.removeFirst() : $0.first ?? .unknown
                })
                return DownloadEnvironmentSnapshot(
                    network: network,
                    isLowPowerModeEnabled: false,
                    thermalState: .nominal
                )
            })
        )
    }
}

private final class StubURLProtocol: URLProtocol {
    enum Answer: Sendable {
        case status(Int)
        case notHTTP
        case failure(URLError.Code)
    }

    struct Request: Sendable {
        let method: String?
        let url: URL?
        let headers: [String: String]
        let body: Data

        func fields() throws -> [String: NSObject] {
            let object = try JSONSerialization.jsonObject(with: body)
            return try #require(object as? [String: NSObject])
        }
    }

    struct Stub: Sendable {
        let answer: Answer
        let events: LockIsolated<[Event]>
        let requests: LockIsolated<[Request]>
    }

    static let stubs = LockIsolated<[URL: Stub]>([:])

    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        guard let url = request.url, let stub = Self.stubs.value[url] else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        stub.events.withValue({ $0.append(.request) })
        let received = Request(
            method: request.httpMethod,
            url: url,
            headers: request.allHTTPHeaderFields ?? [:],
            body: Self.body(of: request)
        )
        stub.requests.withValue({ $0.append(received) })

        switch stub.answer {
        case .status(let status):
            guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            else {
                client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
                return
            }
            finish(with: response)

        case .notHTTP:
            finish(with: URLResponse(url: url, mimeType: nil, expectedContentLength: 0, textEncodingName: nil))

        case .failure(let code):
            client?.urlProtocol(self, didFailWithError: URLError(code))
        }
    }

    private func finish(with response: URLResponse) {
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocolDidFinishLoading(self)
    }

    private static func body(of request: URLRequest) -> Data {
        guard let stream = request.httpBodyStream else { return request.httpBody ?? Data() }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 64 * 1024)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            guard count > 0 else { break }
            data.append(buffer, count: count)
        }
        return data
    }
}
