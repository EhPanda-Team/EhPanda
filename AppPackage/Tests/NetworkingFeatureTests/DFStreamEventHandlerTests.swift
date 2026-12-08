import Foundation
@testable import NetworkingFeature
import Testing

// The stream handler is driven with a fake stream source and a recording delegate: no socket, no
// run loop. The contract under test is the one URLProtocol clients rely on. A request ends with a
// response and then a finish, or with one failure, and never with a finish alone: Foundation's async
// `URLSession.data(for:)` traps when a request finishes without a response and without an error.
@Suite
struct DFStreamEventHandlerTests {
    // MARK: Fakes

    private enum Event: Equatable {
        case response(statusCode: Int)
        case data(Data)
        case failure(String)
        case redirect(URL)
        case finish
    }

    private final class RecordingDelegate: DFRequestDelegate {
        private(set) var events = [Event]()

        func dfRequestDidFinishLoading(_ request: DFRequest) {
            events.append(.finish)
        }
        func dfRequest(_ request: DFRequest, didLoad data: Data) {
            events.append(.data(data))
        }
        func dfRequest(_ request: URLRequest, didFailWithError error: any Error) {
            events.append(.failure((error as NSError).domain))
        }
        func dfRequest(
            _ request: DFRequest, wasRedirectedTo urlRequest: URLRequest, redirectResponse: URLResponse
        ) {
            if let url = urlRequest.url { events.append(.redirect(url)) }
        }
        func dfRequest(
            _ request: DFRequest, didReceive response: URLResponse, cacheStoragePolicy policy: URLCache.StoragePolicy
        ) {
            if let http = response as? HTTPURLResponse { events.append(.response(statusCode: http.statusCode)) }
        }
    }

    private final class FakeSource: DFStreamSource {
        var streamError: (any Error)?
        var responseHead: DFResponseHead?
        var trust: SecTrust? { nil }
        private var pending: Data

        init(head: DFResponseHead?, body: Data = Data(), streamError: (any Error)? = nil) {
            responseHead = head
            pending = body
            self.streamError = streamError
        }

        var hasBytesAvailable: Bool { !pending.isEmpty }

        func read(_ buffer: UnsafeMutablePointer<UInt8>, maxLength len: Int) -> Int {
            let chunk = pending.prefix(len)
            chunk.copyBytes(to: buffer, count: chunk.count)
            pending.removeFirst(chunk.count)
            return chunk.count
        }
    }

    private final class DomainRecorder {
        private(set) var domains = [String?]()
        func record(_ domain: String?) { domains.append(domain) }
    }

    private struct Harness {
        let delegate = RecordingDelegate()
        let handler: DFStreamEventHandler
        let evaluatedDomains = DomainRecorder()

        init(url: String, trusted: Bool = true) throws {
            let requestURL = try #require(URL(string: url))
            let request = try #require(DFRequest(URLRequest(url: requestURL), delegate: delegate))
            let recorder = evaluatedDomains
            handler = DFStreamEventHandler(request: request) { _, domain in
                recorder.record(domain)
                return trusted
            }
        }
    }

    private static let sslFailureDomain = "CFNetwork SSLHandshake failed"

    private static func head(
        statusCode: Int, headerFields: [String: String] = [:], isCompleted: Bool = true, hasResponse: Bool = true
    ) -> DFResponseHead {
        let url = URL(string: "https://dfstream.example/path") ?? URL(filePath: "/")
        let response = hasResponse ? HTTPURLResponse(
            url: url, statusCode: statusCode, httpVersion: "HTTP/1.1", headerFields: headerFields
        ) : nil
        return DFResponseHead(isCompleted: isCompleted, response: response, headerFields: headerFields)
    }

    // MARK: Empty bodies

    /// An empty body never raises `.hasBytesAvailable`; the end of the stream must still deliver the
    /// response, and only then finish.
    @Test(arguments: [200, 204, 404, 500])
    func emptyBodyDeliversTheResponseBeforeFinishing(statusCode: Int) throws {
        let harness = try Harness(url: "https://dfstream.example/path")
        let source = FakeSource(head: Self.head(statusCode: statusCode))

        harness.handler.handle(.endEncountered, from: source)

        #expect(harness.delegate.events == [.response(statusCode: statusCode), .finish])
    }

    /// A 304 carries no `Location`: it is an answer, delivered and finished like any other.
    @Test
    func notModifiedWithoutLocationIsDeliveredAndFinished() throws {
        let harness = try Harness(url: "https://dfstream.example/path")
        let source = FakeSource(head: Self.head(statusCode: 304))

        harness.handler.handle(.endEncountered, from: source)

        #expect(harness.delegate.events == [.response(statusCode: 304), .finish])
    }

    /// A body that arrived first has its response delivered once, ahead of the data, and the end of
    /// the stream does not deliver it again.
    @Test
    func bodyBytesAreDeliveredAfterTheResponseWhichIsSentOnce() throws {
        let harness = try Harness(url: "http://dfstream.example/path")
        let body = Data("hello".utf8)
        let source = FakeSource(head: Self.head(statusCode: 200), body: body)

        harness.handler.handle(.hasBytesAvailable, from: source)
        harness.handler.handle(.endEncountered, from: source)

        #expect(harness.delegate.events == [.response(statusCode: 200), .data(body), .finish])
    }

    // MARK: No response

    /// A complete header that makes no response, or no header at all, ends in one failure and never in
    /// a finish.
    @Test(arguments: [true, false])
    func endWithoutAResponseFailsInsteadOfFinishing(hasHead: Bool) throws {
        let harness = try Harness(url: "http://dfstream.example/path")
        let head = hasHead ? Self.head(statusCode: 200, hasResponse: false) : nil
        let source = FakeSource(head: head)

        harness.handler.handle(.endEncountered, from: source)

        #expect(harness.delegate.events == [.failure(NSURLErrorDomain)])
    }

    /// An incomplete header at the end of the stream is no response either.
    @Test
    func endWithAnIncompleteHeaderFails() throws {
        let harness = try Harness(url: "http://dfstream.example/path")
        let source = FakeSource(head: Self.head(statusCode: 200, isCompleted: false))

        harness.handler.handle(.endEncountered, from: source)

        #expect(harness.delegate.events == [.failure(NSURLErrorDomain)])
    }

    /// Bytes behind a header that makes no response are not handed to the client.
    @Test
    func bytesWithoutAResponseFailAndSendNothingElse() throws {
        let harness = try Harness(url: "http://dfstream.example/path")
        let source = FakeSource(head: Self.head(statusCode: 200, hasResponse: false), body: Data("x".utf8))

        harness.handler.handle(.hasBytesAvailable, from: source)
        harness.handler.handle(.endEncountered, from: source)

        #expect(harness.delegate.events == [.failure(NSURLErrorDomain)])
    }

    /// A stream error at the end is reported as that error, with no response and no finish.
    @Test
    func streamErrorAtTheEndFailsOnce() throws {
        let harness = try Harness(url: "http://dfstream.example/path")
        let error = NSError(domain: "stream", code: 7)
        let source = FakeSource(head: Self.head(statusCode: 200), streamError: error)

        harness.handler.handle(.endEncountered, from: source)

        #expect(harness.delegate.events == [.failure("stream")])
    }

    // MARK: Redirects

    /// A 3xx whose `Location` does not parse and whose response the client does not have fails.
    @Test
    func redirectWithAnUnparsableLocationFails() throws {
        let harness = try Harness(url: "http://dfstream.example/path")
        let source = FakeSource(head: Self.head(statusCode: 302, headerFields: ["Location": ""]))

        harness.handler.handle(.endEncountered, from: source)

        #expect(harness.delegate.events == [.failure(NSURLErrorDomain)])
    }

    /// With the response already delivered (body bytes came first) an unusable `Location` leaves the
    /// 3xx as the answer: finishing is then legitimate.
    @Test
    func redirectWithAnUnparsableLocationFinishesWhenTheResponseWasDelivered() throws {
        let harness = try Harness(url: "http://dfstream.example/path")
        let body = Data("moved".utf8)
        let source = FakeSource(
            head: Self.head(statusCode: 302, headerFields: ["Location": ""]), body: body
        )

        harness.handler.handle(.hasBytesAvailable, from: source)
        harness.handler.handle(.endEncountered, from: source)

        #expect(harness.delegate.events == [.response(statusCode: 302), .data(body), .finish])
    }

    /// A 3xx with a usable `Location` is followed once, with no finish.
    @Test
    func redirectWithALocationIsFollowed() throws {
        let harness = try Harness(url: "http://dfstream.example/path")
        let target = "http://dfstream.example/next"
        let source = FakeSource(head: Self.head(statusCode: 302, headerFields: ["location": target]))

        harness.handler.handle(.endEncountered, from: source)

        #expect(try harness.delegate.events == [.redirect(#require(URL(string: target)))])
    }

    // MARK: Trust

    /// A failed trust check reports one failure and stops the request: neither the response, nor the
    /// data, nor a finish reaches the client afterwards, even if the stream keeps raising events.
    @Test
    func trustFailureFailsOnceAndNothingFollows() throws {
        let harness = try Harness(url: "https://dfstream.example/path", trusted: false)
        let body = Data("secret".utf8)
        let source = FakeSource(head: Self.head(statusCode: 200), body: body)

        harness.handler.handle(.hasBytesAvailable, from: source)
        harness.handler.handle(.hasBytesAvailable, from: source)
        harness.handler.handle(.endEncountered, from: source)

        #expect(harness.delegate.events == [.failure(Self.sslFailureDomain)])
    }

    /// The empty-body path evaluates the trust too: an untrusted HTTPS response is never delivered.
    @Test
    func trustFailureOnAnEmptyBodyFailsWithoutAResponse() throws {
        let harness = try Harness(url: "https://dfstream.example/path", trusted: false)
        let source = FakeSource(head: Self.head(statusCode: 204))

        harness.handler.handle(.endEncountered, from: source)

        #expect(harness.delegate.events == [.failure(Self.sslFailureDomain)])
    }

    /// A redirect is a response too: an untrusted HTTPS server cannot send the client elsewhere.
    @Test
    func trustFailureOnARedirectFailsWithoutRedirecting() throws {
        let harness = try Harness(url: "https://dfstream.example/path", trusted: false)
        let source = FakeSource(
            head: Self.head(statusCode: 302, headerFields: ["Location": "https://elsewhere.example/"])
        )

        harness.handler.handle(.endEncountered, from: source)

        #expect(harness.delegate.events == [.failure(Self.sslFailureDomain)])
    }

    /// The trust is evaluated once per request, against the domain of the request.
    @Test
    func trustIsEvaluatedOncePerRequestAgainstTheRequestDomain() throws {
        let harness = try Harness(url: "https://dfstream.example/path")
        let source = FakeSource(head: Self.head(statusCode: 200), body: Data("a".utf8))

        harness.handler.handle(.hasBytesAvailable, from: source)
        harness.handler.handle(.endEncountered, from: source)

        #expect(harness.evaluatedDomains.domains == ["dfstream.example"])
        #expect(harness.delegate.events.first == .response(statusCode: 200))
    }

    /// A plain HTTP request has no trust to check.
    @Test
    func plainHTTPSkipsTheTrustCheck() throws {
        let harness = try Harness(url: "http://dfstream.example/path", trusted: false)
        let source = FakeSource(head: Self.head(statusCode: 204))

        harness.handler.handle(.endEncountered, from: source)

        #expect(harness.evaluatedDomains.domains.isEmpty)
        #expect(harness.delegate.events == [.response(statusCode: 204), .finish])
    }

    /// With no server trust available the default evaluator fails closed.
    @Test
    func missingServerTrustFailsTheDefaultEvaluator() {
        #expect(DFStreamEventHandler.evaluate(nil, domain: "dfstream.example") == false)
    }
}
