import AppModels
import AppTools
import Foundation
@testable import ImageSearchClient
@testable import NetworkingFeature
import Synchronization
import Testing

private let sampleHash = "0123456789abcdef0123456789abcdef01234567"

@Suite
struct ImageSearchClientTests {
    @Test
    func signedOutExHentaiFailsImmediatelyWithoutSendingNetworkRequest() async throws {
        let tracker = UploadStubTracker()
        defer { tracker.tearDown() }

        let mysteryIgneous = try makeCookie(
            host: "exhentai.org",
            name: Defaults.Cookie.igneous,
            value: Defaults.Cookie.mystery
        )
        let member = try makeCookie(host: "exhentai.org", name: Defaults.Cookie.ipbMemberId, value: "100")
        let pass = try makeCookie(host: "exhentai.org", name: Defaults.Cookie.ipbPassHash, value: "abc")

        let scenarios: [[HTTPCookie]] = [
            [],
            [member, pass],
            [member, pass, mysteryIgneous]
        ]

        for cookies in scenarios {
            let client = ImageSearchClient.makeLive(
                cookiesForHost: { _ in cookies },
                uploader: makeUploader(tracker: tracker),
                hostResolver: ImageSearchUploadHostResolver(discoverUploadHost: { _ in nil })
            )
            let error = await captureUploadError(client: client, host: .exhentai)
            #expect(error == .loginRequired)
        }
        #expect(tracker.requests.isEmpty)
    }

    @Test
    func signedInExHentaiForwardsOnlyExHentaiCookiesToVerifiedEndpoint() async throws {
        let redirectURL = "https://exhentai.org/?f_shash=\(sampleHash)&fs_from=image.jpg"
        let tracker = UploadStubTracker(
            handler: { request in
                guard let url = request.url else {
                    return .transportFailure(.badURL)
                }
                if url == Defaults.URL.imageLookupExhentai {
                    return .redirect(status: 302, location: redirectURL)
                }
                return .transportFailure(.cannotConnectToHost)
            }
        )
        defer { tracker.tearDown() }

        let ehCookie = try makeCookie(host: "e-hentai.org", name: "eh_only", value: "eh_secret")
        let exCookies = try [
            makeCookie(host: "exhentai.org", name: Defaults.Cookie.ipbMemberId, value: "42"),
            makeCookie(host: "exhentai.org", name: Defaults.Cookie.ipbPassHash, value: "hash42"),
            makeCookie(host: "exhentai.org", name: Defaults.Cookie.igneous, value: "ign42")
        ]

        let client = ImageSearchClient.makeLive(
            cookiesForHost: { host in
                host == .exhentai ? exCookies : [ehCookie]
            },
            uploader: makeUploader(tracker: tracker),
            hostResolver: ImageSearchUploadHostResolver(discoverUploadHost: { _ in nil })
        )

        let events = try await collectEvents(client: client, host: .exhentai)

        #expect(events.last == .completed(try #require(URL(string: redirectURL))))
        #expect(tracker.requests.count == 1)
        let request = try #require(tracker.requests.first)
        #expect(request.url == Defaults.URL.imageLookupExhentai)
        let cookieHeader = try #require(request.value(forHTTPHeaderField: "Cookie"))
        #expect(cookieHeader.contains("ipb_member_id=42"))
        #expect(cookieHeader.contains("ipb_pass_hash=hash42"))
        #expect(cookieHeader.contains("igneous=ign42"))
        #expect(!cookieHeader.contains("eh_only"))
    }

    @Test
    func networkFailureTriggersUlhostFallbackAndCachesDiscoveredEndpointInSession() async throws {
        let fallbackEndpoint = try #require(
            URL(string: "https://upld2.exhentai.org/upld/image_lookup.php")
        )
        let redirectURL = "https://exhentai.org/?f_shash=\(sampleHash)&fs_from=image.jpg"
        let discoveryCalls = Mutex(0)

        let tracker = UploadStubTracker(
            handler: { request in
                if request.url == Defaults.URL.imageLookupExhentai {
                    return .transportFailure(.cannotConnectToHost)
                }
                if request.url == fallbackEndpoint {
                    return .redirect(status: 302, location: redirectURL)
                }
                return .transportFailure(.badURL)
            }
        )
        defer { tracker.tearDown() }

        let exCookies = try [
            makeCookie(host: "exhentai.org", name: Defaults.Cookie.ipbMemberId, value: "42"),
            makeCookie(host: "exhentai.org", name: Defaults.Cookie.ipbPassHash, value: "hash42"),
            makeCookie(host: "exhentai.org", name: Defaults.Cookie.igneous, value: "ign42")
        ]

        let resolver = ImageSearchUploadHostResolver { _ in
            discoveryCalls.withLock {
                $0 += 1
            }
            return fallbackEndpoint
        }
        let client = ImageSearchClient.makeLive(
            cookiesForHost: { _ in exCookies },
            uploader: makeUploader(tracker: tracker),
            hostResolver: resolver
        )

        let firstEvents = try await collectEvents(client: client, host: .exhentai)
        #expect(firstEvents.last == .completed(try #require(URL(string: redirectURL))))
        #expect(discoveryCalls.withLock({ $0 }) == 1)
        #expect(tracker.requests.map(\.url) == [Defaults.URL.imageLookupExhentai, fallbackEndpoint])

        // Subsequent upload in the same session uses the cached fallback endpoint directly.
        let secondEvents = try await collectEvents(client: client, host: .exhentai)
        #expect(secondEvents.last == .completed(try #require(URL(string: redirectURL))))
        #expect(discoveryCalls.withLock({ $0 }) == 1)
        #expect(
            tracker.requests.map(\.url)
                == [Defaults.URL.imageLookupExhentai, fallbackEndpoint, fallbackEndpoint]
        )
    }

    @Test(arguments: [
        (200, "Please wait a bit longer between each file search.", ImageSearchError.rateLimited),
        (413, "", ImageSearchError.refusedFile)
    ])
    func rateLimitAndRefusalNeverTriggerUlhostFallbackRetry(
        status: Int,
        body: String,
        expectedError: ImageSearchError
    ) async {
        let discoveryCalls = Mutex(0)
        let tracker = UploadStubTracker(
            handler: { _ in
                .http(status: status, data: Data(body.utf8))
            }
        )
        defer { tracker.tearDown() }

        let fallbackURL = URL(string: "https://upld2.e-hentai.org/image_lookup.php")
        let resolver = ImageSearchUploadHostResolver { _ in
            discoveryCalls.withLock {
                $0 += 1
            }
            return fallbackURL
        }
        let client = ImageSearchClient.makeLive(
            cookiesForHost: { _ in [] },
            uploader: makeUploader(tracker: tracker),
            hostResolver: resolver
        )

        let error = await captureUploadError(client: client, host: .ehentai)

        #expect(error == expectedError)
        #expect(discoveryCalls.withLock({ $0 }) == 0)
        #expect(tracker.requests.count == 1)
    }

    // MARK: - Helpers

    private static let samplePayload = ImageSearchUploadPayload(
        data: Data([0xFF, 0xD8, 0xFF, 0xD9]),
        filename: "image.jpg",
        mimeType: "image/jpeg"
    )

    private func makeCookie(host: String, name: String, value: String) throws -> HTTPCookie {
        try #require(
            HTTPCookie(properties: [
                .domain: host,
                .path: "/",
                .name: name,
                .value: value,
                .secure: "TRUE"
            ])
        )
    }

    private func makeUploader(tracker: UploadStubTracker) -> ImageSearchUploader {
        ImageSearchUploader {
            let configuration = URLSessionConfiguration.ephemeral
            configuration.protocolClasses = [ClientStubURLProtocol.self]
            configuration.httpAdditionalHeaders = [
                ClientStubURLProtocol.tokenHeader: tracker.token.uuidString
            ]
            return configuration
        }
    }

    private func collectEvents(
        client: ImageSearchClient,
        host: GalleryHost
    ) async throws -> [ImageSearchUploadEvent] {
        var events = [ImageSearchUploadEvent]()
        for try await event in client.upload(host, Self.samplePayload, ImageSearchOptions()) {
            events.append(event)
        }
        return events
    }

    private func captureUploadError(
        client: ImageSearchClient,
        host: GalleryHost
    ) async -> ImageSearchError? {
        do {
            for try await _ in client.upload(host, Self.samplePayload, ImageSearchOptions()) {}
            return nil
        } catch let error as ImageSearchError {
            return error
        } catch {
            Issue.record("Unexpected error: \(error)")
            return nil
        }
    }
}

// MARK: - Isolated Stub Protocol

private enum ClientStubResponse: Sendable {
    case redirect(status: Int, location: String)
    case http(status: Int, data: Data)
    case transportFailure(URLError.Code)
}

private final class UploadStubTracker: Sendable {
    let token = UUID()
    private let handler: @Sendable (URLRequest) -> ClientStubResponse
    private let recordedRequests = Mutex([URLRequest]())

    init(
        handler: @escaping @Sendable (URLRequest) -> ClientStubResponse = { _ in
            .transportFailure(.unknown)
        }
    ) {
        self.handler = handler
        ClientStubURLProtocol.register(tracker: self, for: token)
    }

    var requests: [URLRequest] {
        recordedRequests.withLock({ $0 })
    }

    func recordAndRespond(for request: URLRequest) -> ClientStubResponse {
        recordedRequests.withLock {
            $0.append(request)
        }
        return handler(request)
    }

    func tearDown() {
        ClientStubURLProtocol.removeTracker(for: token)
    }
}

private final class ClientStubURLProtocol: URLProtocol {
    static let tokenHeader = "X-EhPanda-Client-Stub-Token"
    private static let registry = Mutex<[UUID: UploadStubTracker]>([:])
    private let isStopped = Mutex(false)

    override static func canInit(with request: URLRequest) -> Bool {
        true
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    static func register(tracker: UploadStubTracker, for token: UUID) {
        registry.withLock({ $0[token] = tracker })
    }

    static func removeTracker(for token: UUID) {
        registry.withLock({ $0[token] = nil })
    }

    override func startLoading() {
        guard let tokenValue = request.value(forHTTPHeaderField: Self.tokenHeader),
              let token = UUID(uuidString: tokenValue),
              let tracker = Self.registry.withLock({ $0[token] })
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }

        var recorded = request
        recorded.setValue(nil, forHTTPHeaderField: Self.tokenHeader)

        switch tracker.recordAndRespond(for: recorded) {
        case .redirect(let status, let location):
            guard let url = request.url,
                  let resolvedLocation = URL(string: location, relativeTo: url)?.absoluteURL,
                  let response = HTTPURLResponse(
                      url: url,
                      statusCode: status,
                      httpVersion: "HTTP/1.1",
                      headerFields: ["Location": location]
                  )
            else {
                client?.urlProtocol(self, didFailWithError: URLError(.badURL))
                return
            }
            client?.urlProtocol(
                self,
                wasRedirectedTo: URLRequest(url: resolvedLocation),
                redirectResponse: response
            )
            if !isStopped.withLock({ $0 }) {
                client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
                client?.urlProtocolDidFinishLoading(self)
            }

        case .http(let status, let data):
            guard let url = request.url,
                  let response = HTTPURLResponse(
                      url: url,
                      statusCode: status,
                      httpVersion: "HTTP/1.1",
                      headerFields: nil
                  )
            else {
                client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
                return
            }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)

        case .transportFailure(let code):
            client?.urlProtocol(self, didFailWithError: URLError(code))
        }
    }

    override func stopLoading() {
        isStopped.withLock({ $0 = true })
    }
}
