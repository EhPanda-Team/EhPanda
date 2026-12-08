import AppModels
public import Foundation
import OSLogExt

private let logger = Logger(category: .init(describing: DFStreamEventHandler.self))

/// What the stream handler needs from the HTTP read stream. `InputStream` is the real source; tests
/// drive the handler with a fake so no socket is opened.
protocol DFStreamSource: AnyObject {
    var streamError: (any Error)? { get }
    var hasBytesAvailable: Bool { get }
    var trust: SecTrust? { get }
    var responseHead: DFResponseHead? { get }
    func read(_ buffer: UnsafeMutablePointer<UInt8>, maxLength len: Int) -> Int
}

/// The response header of a read stream: whether it is complete, the response it makes, and its raw fields.
struct DFResponseHead {
    let isCompleted: Bool
    let response: HTTPURLResponse?
    let headerFields: [String: String]

    init(isCompleted: Bool, response: HTTPURLResponse?, headerFields: [String: String]) {
        self.isCompleted = isCompleted
        self.response = response
        self.headerFields = headerFields
    }

    init?(message: CFHTTPMessage?) {
        guard let message else { return nil }
        self.init(
            isCompleted: message.isCompleted,
            response: message.httpResponse(),
            headerFields: message.allHeaderFields
        )
    }

    var location: String? {
        headerFields.first(where: { $0.key.lowercased() == "location" })?.value
    }
}

extension InputStream: DFStreamSource {
    var responseHead: DFResponseHead? { DFResponseHead(message: httpMessage()) }
}

public class DFStreamEventHandler: NSObject {
    private var request: DFRequest
    private let trustEvaluator: (SecTrust?, String?) -> Bool
    private var receivedResponse = false
    private var hasEvaluated = false

    public convenience init(request: DFRequest) {
        self.init(request: request, trustEvaluator: DFStreamEventHandler.evaluate)
    }

    init(request: DFRequest, trustEvaluator: @escaping (SecTrust?, String?) -> Bool) {
        self.request = request
        self.trustEvaluator = trustEvaluator
    }

    /// Evaluates the server trust against the SSL policy of `domain` (the basic X.509 policy when nil).
    /// Fails closed when there is no trust.
    static func evaluate(_ serverTrust: SecTrust?, domain: String?) -> Bool {
        guard let serverTrust = serverTrust else { return false }

        var policies: [SecPolicy] = []
        if let domain = domain {
            policies.append(SecPolicyCreateSSL(true, domain as CFString))
        } else {
            policies.append(SecPolicyCreateBasicX509())
        }
        SecTrustSetPolicies(serverTrust, policies as CFArray)

        var error: CFError?
        if SecTrustEvaluateWithError(serverTrust, &error) {
            return true
        } else {
            logger.error("\(String(describing: error), privacy: .public)")
            return false
        }
    }
}

// MARK: Handlers
private extension DFStreamEventHandler {
    func readIfHasBytesAvailable(_ stream: some DFStreamSource) {
        guard let head = stream.responseHead, head.isCompleted else { return }

        guard deliverResponseIfNeeded(head, stream: stream) else { return }

        guard stream.hasBytesAvailable else { return }
        let data = readData(from: stream)

        request.delegate?.dfRequest(request, didLoad: data)
    }

    /// Hands the client its response, once. Returns whether the client has its response; when it
    /// returns false the request has already failed and stopped.
    @discardableResult
    func deliverResponseIfNeeded(_ head: DFResponseHead, stream: some DFStreamSource) -> Bool {
        if receivedResponse { return true }
        guard let resp = checkedResponse(head, stream: stream) else { return false }

        receivedResponse = true
        request.delegate?.dfRequest(
            request, didReceive: resp,
            cacheStoragePolicy: .notAllowed
        )
        return true
    }

    /// The response of a complete header, once the trust of an HTTPS request has been evaluated and
    /// passed, so no response (or redirect) reaches the client without it. A header that makes no
    /// response, or a failed trust check, fails and stops the request and returns nil.
    func checkedResponse(_ head: DFResponseHead, stream: some DFStreamSource) -> HTTPURLResponse? {
        guard let resp = head.response else {
            fail(URLError(.badServerResponse))
            return nil
        }
        guard evaluateTrustIfNeeded(stream) else { return nil }
        return resp
    }

    /// Checks the server trust of an HTTPS request once. On failure it reports the failure and stops
    /// the request, so nothing else reaches the client afterwards.
    func evaluateTrustIfNeeded(_ stream: some DFStreamSource) -> Bool {
        guard request.request.isHTTPS, hasEvaluated == false else { return true }

        if trustEvaluator(stream.trust, request.request.domain) {
            hasEvaluated = true
            return true
        }
        fail(NSError(domain: "CFNetwork SSLHandshake failed", code: -9870, userInfo: nil))
        return false
    }

    /// Reports one failure to the client and stops the request.
    func fail(_ error: any Error) {
        request.delegate?.dfRequest(request.request, didFailWithError: error)
        request.stop()
    }

    func readData(from stream: some DFStreamSource) -> Data {
        var data = Data()

        let bufferSize = 1024 * 16
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)

        let readCount = stream.read(buffer, maxLength: bufferSize)
        if readCount > 0 { data.append(buffer, count: readCount) }

        buffer.deallocate()
        buffer.deinitialize(count: bufferSize)
        return data
    }
}

// MARK: StreamDelegate
extension DFStreamEventHandler: StreamDelegate {
    public func stream(_ aStream: Stream, handle eventCode: Stream.Event) {
        guard let input = aStream as? InputStream else {
            logger.error("Unexpected stream, should be a InputStream, but \(aStream, privacy: .public).")
            return
        }

        autoreleasepool {
            handle(eventCode, from: input)
        }
    }

    func handle(_ eventCode: Stream.Event, from input: some DFStreamSource) {
        switch eventCode {
        case .openCompleted:
            openCompleted()
        case .hasBytesAvailable:
            readIfHasBytesAvailable(input)
        case .endEncountered:
            endEncountered(input)
        case .errorOccurred:
            errorOccurred(input.streamError)
        default:
            defaultHandle(event: eventCode)
        }
    }
}

private extension DFStreamEventHandler {
    func openCompleted() {
        if !request.request.urlContainsImageURL {
            let urlString = request.request.url?.absoluteString ?? ""
            logger.debug("Stream open completed for: \(urlString).")
        }
    }

    func endEncountered(_ stream: some DFStreamSource) {
        if !request.request.urlContainsImageURL {
            let urlString = request.request.url?.absoluteString ?? ""
            logger.debug("Stream end off for: \(urlString).")
        }

        if let error = stream.streamError {
            errorOccurred(error)
            return
        }
        guard let head = stream.responseHead, head.isCompleted else {
            fail(URLError(.badServerResponse))
            return
        }

        if let resp = head.response, (300..<400).contains(resp.statusCode) {
            redirectOrFinish(head, response: resp, stream: stream)
        } else if deliverResponseIfNeeded(head, stream: stream) {
            finish()
        }
    }

    /// A 3xx with a `Location` is followed. A 3xx without one (a 304, for example) is an answer like
    /// any other. A `Location` that does not parse leaves the 3xx as the answer when the client has
    /// it already, and fails the request when not: no 3xx is delivered as a response and a redirect.
    func redirectOrFinish(_ head: DFResponseHead, response resp: HTTPURLResponse, stream: some DFStreamSource) {
        guard let location = head.location else {
            if deliverResponseIfNeeded(head, stream: stream) { finish() }
            return
        }
        guard var url = URL(string: location) else {
            if receivedResponse {
                finish()
            } else {
                fail(URLError(.badServerResponse))
            }
            return
        }
        guard checkedResponse(head, stream: stream) != nil else { return }

        if ["/", "/popular", "/watched"].contains(url.absoluteString)
            || ["/?f_search"].contains(where: url.absoluteString.contains),
           let domain = request.request.domainWithScheme,
           let originalURL = URL(string: domain) {
            url = originalURL.appending(path: url.absoluteString)
        }

        logger.warning("Request redirected to: \(url.absoluteString).")

        var req = URLRequest(url: url)
        req.httpMethod = "GET"

        request.delegate?.dfRequest(
            request,
            wasRedirectedTo: req,
            redirectResponse: resp
        )
    }

    /// Completes the request. Only called once the client has its response.
    func finish() {
        if !request.request.urlContainsImageURL {
            let urlString = request.request.url?.absoluteString ?? ""
            logger.debug("Request loading finished for: \(urlString).")
        }
        request.delegate?.dfRequestDidFinishLoading(request)
    }

    func errorOccurred(_ error: (any Error)?) {
        if let err = error as NSError? {
            if !request.request.urlContainsImageURL {
                let urlString = request.request.url?.absoluteString ?? ""
                logger.error("Occurred error: \(err, privacy: .public) for: \(urlString).")
            }
            request.delegate?.dfRequest(
                request.request,
                didFailWithError: err
            )
        }
        request.stop()
    }

    func defaultHandle(event: Stream.Event) {
        logger.error("An unexpected event: \(String(describing: event), privacy: .public) occurred.")
    }
}
