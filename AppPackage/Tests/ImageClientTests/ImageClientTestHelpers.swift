import AppModels
import AppTools
import CoreGraphics
import Foundation
import ImageClient
import ImageIO
import Synchronization
import Testing
import TestingSupport
import UniformTypeIdentifiers

/// Removes a per-test temporary item, ignoring any failure.
///
/// Every call site is a `defer` teardown of a UUID-scoped directory under the system temporary
/// directory. A `defer` body cannot throw, and no case asserts on the removal: the directory is
/// unique per test, so a leftover cannot leak into another case. Silence is therefore the correct
/// behaviour, and stating it once here keeps the rationale from drifting across the call sites.
func removeTemporaryItem(at url: URL) {
    do {
        try FileManager.default.removeItem(at: url)
    } catch {
        // Deliberately ignored — see the note above.
    }
}

func makeIsolatedDataCache() -> (cache: DataCache, rootURL: URL) {
    let rootURL = FileManager.default.temporaryDirectory
        .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    return (DataCache(configuration: .init(rootURL: rootURL)), rootURL)
}

func makeStubbedSession() -> (session: URLSession, sessionID: String) {
    let sessionID = UUID().uuidString
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [SharedSessionStubURLProtocol.self]
    configuration.httpAdditionalHeaders = [
        SharedSessionStubURLProtocol.headerKey: sessionID
    ]
    return (URLSession(configuration: configuration), sessionID)
}

func makeImageClient(dataCache: DataCache, urlSession: URLSession) -> ImageClient {
    var client = ImageClient.live
    client.dataCache = dataCache
    client.urlSession = urlSession
    return client
}

func makePNGData() throws -> Data {
    let colorSpace = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    let context = try #require(CGContext(
        data: nil, width: 2, height: 2, bitsPerComponent: 8, bytesPerRow: 0,
        space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ))
    context.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
    let cgImage = try #require(context.makeImage())
    let data = NSMutableData()
    let destination = try #require(CGImageDestinationCreateWithData(
        data, UTType.png.identifier as CFString, 1, nil
    ))
    CGImageDestinationAddImage(destination, cgImage, nil)
    try #require(CGImageDestinationFinalize(destination))
    return data as Data
}

func fixtureData(resource: String, pathExtension: String) throws -> Data {
    let fixtureURL = try #require(
        TestFixtures.url(forResource: resource, withExtension: pathExtension)
    )
    return try Data(contentsOf: fixtureURL)
}

func makeHTTPResponse(url: URL, statusCode: Int) throws -> HTTPURLResponse {
    guard let response = HTTPURLResponse(
        url: url,
        statusCode: statusCode,
        httpVersion: nil,
        headerFields: nil
    ) else {
        throw AppError.unknown
    }
    return response
}

final class HangingURLProtocol: URLProtocol {
    override static func canInit(with request: URLRequest) -> Bool {
        true
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {}

    override func stopLoading() {
        client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
    }
}

final class SharedSessionStubURLProtocol: URLProtocol {
    static let headerKey = "X-TestSession-ID"

    private static let handlers = SharedSessionStubHandlers()

    static func setHandler(
        for sessionID: String,
        handler: @escaping @Sendable (URLRequest) throws -> (response: HTTPURLResponse, data: Data)
    ) {
        handlers.setHandler(for: sessionID, handler: handler)
    }

    static func removeHandler(for sessionID: String) {
        handlers.removeHandler(for: sessionID)
    }

    private static func handler(
        for request: URLRequest
    ) -> (@Sendable (URLRequest) throws -> (response: HTTPURLResponse, data: Data))? {
        guard let sessionID = request.value(forHTTPHeaderField: headerKey) else {
            return nil
        }
        return handlers.handler(for: sessionID)
    }

    override static func canInit(with request: URLRequest) -> Bool {
        handler(for: request) != nil
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let handler = Self.handler(for: request) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

private final class SharedSessionStubHandlers: Sendable {
    private let handlers = Mutex<
        [String: @Sendable (URLRequest) throws -> (response: HTTPURLResponse, data: Data)]
    >([:])

    func setHandler(
        for sessionID: String,
        handler: @escaping @Sendable (URLRequest) throws -> (response: HTTPURLResponse, data: Data)
    ) {
        handlers.withLock({ $0[sessionID] = handler })
    }

    func removeHandler(for sessionID: String) {
        handlers.withLock({ $0[sessionID] = nil })
    }

    func handler(
        for sessionID: String
    ) -> (@Sendable (URLRequest) throws -> (response: HTTPURLResponse, data: Data))? {
        handlers.withLock({ $0[sessionID] })
    }
}
