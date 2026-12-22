import Foundation
import Synchronization

final class CapturingURLProtocol: URLProtocol {
    struct CapturedRequest: Sendable {
        let method: String?
        let url: URL?
        let headers: [String: String]
        let timeoutInterval: TimeInterval
        let body: Data
    }

    enum Answer: Sendable {
        case http(statusCode: Int, headers: [String: String] = [:], body: Data = Data())
        case nonHTTP
        case failure(URLError.Code)
    }

    private struct Storage: Sendable {
        var answers: [URL: Answer] = [:]
        var captured: [URL: [CapturedRequest]] = [:]
    }

    private static let storage = Mutex(Storage())

    static func register(url: URL, answer: Answer) {
        storage.withLock { state in
            state.answers[url] = answer
            state.captured[url] = []
        }
    }

    static func clear(url: URL) {
        storage.withLock { state in
            state.answers.removeValue(forKey: url)
            state.captured.removeValue(forKey: url)
        }
    }

    static func capturedRequests(for url: URL) -> [CapturedRequest] {
        storage.withLock({ $0.captured[url] ?? [] })
    }

    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [CapturingURLProtocol.self]
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        configuration.urlCredentialStorage = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        return URLSession(configuration: configuration)
    }

    static func headerValue(_ name: String, in headers: [String: String]) -> String? {
        let lowered = name.lowercased()
        for (key, value) in headers where key.lowercased() == lowered {
            return value
        }
        return nil
    }

    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        guard let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }

        let capturedRequest = CapturedRequest(
            method: request.httpMethod,
            url: url,
            headers: request.allHTTPHeaderFields ?? [:],
            timeoutInterval: request.timeoutInterval,
            body: Self.readBody(from: request)
        )

        let answer: Answer? = Self.storage.withLock { state in
            guard let registered = state.answers.removeValue(forKey: url) else {
                return nil
            }
            state.captured[url, default: []].append(capturedRequest)
            return registered
        }

        guard let answer else {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }

        switch answer {
        case .http(let statusCode, let headers, let body):
            guard let response = HTTPURLResponse(
                url: url,
                statusCode: statusCode,
                httpVersion: "HTTP/1.1",
                headerFields: headers
            ) else {
                client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
                return
            }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: body)
            client?.urlProtocolDidFinishLoading(self)

        case .nonHTTP:
            let response = URLResponse(
                url: url,
                mimeType: nil,
                expectedContentLength: 0,
                textEncodingName: nil
            )
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocolDidFinishLoading(self)

        case .failure(let code):
            client?.urlProtocol(self, didFailWithError: URLError(code))
        }
    }

    private static func readBody(from request: URLRequest) -> Data {
        if let body = request.httpBody {
            return body
        }
        guard let stream = request.httpBodyStream else {
            return Data()
        }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let bufferSize = 64 * 1024
        var buffer = [UInt8](repeating: 0, count: bufferSize)
        while stream.hasBytesAvailable {
            let readCount = stream.read(&buffer, maxLength: bufferSize)
            if readCount <= 0 {
                break
            }
            data.append(buffer, count: readCount)
        }
        return data
    }
}
