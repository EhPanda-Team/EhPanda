import AppModels
import AppTools
import Foundation
@testable import NetworkingFeature
import Synchronization
import Testing

private let sampleHash = "0123456789abcdef0123456789abcdef01234567"

@Suite
struct ImageSearchRequestTests {
    // MARK: - Stage 1 Upload Transport

    @Test
    func capturesEHentai302RedirectWithoutFollowing() async throws {
        let redirectTarget = "https://e-hentai.org/?f_shash=\(sampleHash)&fs_from=image.jpg"
        let handle = makeUploadStub(step: .redirect(status: 302, location: redirectTarget))
        defer { handle.tearDown() }

        let uploader = makeUploader(for: handle)
        let events = try await collectUploadEvents(
            from: uploader.upload(
                payload: Self.samplePayload,
                options: ImageSearchOptions(useSimilarityScan: true, onlySearchCovers: false),
                host: .ehentai
            )
        )

        #expect(handle.requests.count == 1)
        let request = try #require(handle.requests.first)
        #expect(request.httpMethod == "POST")
        #expect(request.url == Defaults.URL.imageLookupEhentai)
        #expect(request.httpShouldHandleCookies == false)
        #expect(request.value(forHTTPHeaderField: "Origin") == "https://e-hentai.org")
        #expect(request.value(forHTTPHeaderField: "Referer") == "https://e-hentai.org/")

        let body = try #require(request.httpBody.flatMap({ String(data: $0, encoding: .isoLatin1) }))
        #expect(body.contains("name=\"sfile\"; filename=\"image.jpg\""))
        #expect(body.contains("name=\"f_sfile\"\r\n\r\nFile Search\r\n"))
        #expect(body.contains("name=\"fs_similar\"\r\n\r\non\r\n"))
        #expect(!body.contains("fs_covers"))
        #expect(!body.contains("fs_exp"))

        #expect(events.last == .completed(try #require(URL(string: redirectTarget))))
        let progressValues = events.compactMap { event -> Double? in
            guard case .progress(let value) = event else { return nil }
            return value
        }
        #expect(!progressValues.isEmpty)
        #expect(progressValues.allSatisfy({ (0.0...1.0).contains($0) }))
    }

    @Test
    func forwardsExplicitCookiesToExHentaiUploadEndpointAndCapturesRedirect() async throws {
        let redirectTarget = "https://exhentai.org/?f_shash=\(sampleHash)&fs_from=image.jpg"
        let handle = makeUploadStub(step: .redirect(status: 302, location: redirectTarget))
        defer { handle.tearDown() }

        let cookies = try makeExHentaiSessionCookies()
        let uploader = makeUploader(for: handle)
        let events = try await collectUploadEvents(
            from: uploader.upload(
                payload: Self.samplePayload,
                options: ImageSearchOptions(useSimilarityScan: false, onlySearchCovers: true),
                host: .exhentai,
                cookies: cookies
            )
        )

        #expect(handle.requests.count == 1)
        let request = try #require(handle.requests.first)
        #expect(request.url == Defaults.URL.imageLookupExhentai)
        #expect(request.value(forHTTPHeaderField: "Origin") == "https://exhentai.org")
        #expect(request.value(forHTTPHeaderField: "Referer") == "https://exhentai.org/")

        let cookieHeader = try #require(request.value(forHTTPHeaderField: "Cookie"))
        #expect(cookieHeader.contains("ipb_member_id=12345"))
        #expect(cookieHeader.contains("ipb_pass_hash=deadbeef"))
        #expect(cookieHeader.contains("igneous=cafebabe"))
        #expect(events.last == .completed(try #require(URL(string: redirectTarget))))
    }

    @Test
    func uploadDelegateEmitsMonotonicClampedProgressBeforeCompletion() async throws {
        let endpoint = Defaults.URL.imageLookupEhentai
        let redirectTarget = try #require(URL(string: "https://e-hentai.org/?f_shash=\(sampleHash)"))
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        let dummyTask = session.dataTask(with: endpoint)

        let events = try await collectUploadEvents(
            from: AsyncThrowingStream { continuation in
                let delegate = ImageSearchUploadDelegate(
                    host: .ehentai,
                    endpointURL: endpoint,
                    continuation: continuation
                )
                delegate.urlSession(
                    session,
                    task: dummyTask,
                    didSendBodyData: 0,
                    totalBytesSent: 0,
                    totalBytesExpectedToSend: 100
                )
                delegate.urlSession(
                    session,
                    task: dummyTask,
                    didSendBodyData: 25,
                    totalBytesSent: 25,
                    totalBytesExpectedToSend: 100
                )
                delegate.urlSession(
                    session,
                    task: dummyTask,
                    didSendBodyData: 25,
                    totalBytesSent: 50,
                    totalBytesExpectedToSend: 100
                )
                delegate.urlSession(
                    session,
                    task: dummyTask,
                    didSendBodyData: 0,
                    totalBytesSent: 50,
                    totalBytesExpectedToSend: 100
                )
                delegate.urlSession(
                    session,
                    task: dummyTask,
                    didSendBodyData: 100,
                    totalBytesSent: 150,
                    totalBytesExpectedToSend: 100
                )
                let redirectResponse = HTTPURLResponse(
                    url: endpoint,
                    statusCode: 302,
                    httpVersion: "HTTP/1.1",
                    headerFields: ["Location": redirectTarget.absoluteString]
                )
                if let redirectResponse {
                    delegate.urlSession(
                        session,
                        task: dummyTask,
                        willPerformHTTPRedirection: redirectResponse,
                        newRequest: URLRequest(url: redirectTarget),
                        completionHandler: { _ in }
                    )
                }
                delegate.urlSession(session, task: dummyTask, didCompleteWithError: nil)
            }
        )

        #expect(
            events == [
                .progress(0),
                .progress(0.25),
                .progress(0.5),
                .progress(1),
                .completed(redirectTarget)
            ]
        )
    }

    @Test
    func taskCancellationStopsUnderlyingUploadImmediatelyWithoutSurfacingError() async throws {
        let handle = makeUploadStub(step: .hang)
        defer { handle.tearDown() }

        let uploader = makeUploader(for: handle)
        let uploadTask = Task {
            var received = [ImageSearchUploadEvent]()
            for try await event in uploader.upload(
                payload: Self.samplePayload,
                options: ImageSearchOptions(),
                host: .ehentai
            ) {
                received.append(event)
            }
            return received
        }

        await handle.waitUntilStarted()
        uploadTask.cancel()
        await handle.waitUntilStopped()

        let received = try await uploadTask.value
        #expect(received.isEmpty)
        #expect(handle.requests.count == 1)
    }

    @Test
    func classifiesPlainTextRateLimitResponse() async throws {
        let handle = makeUploadStub(
            step: .http(
                status: 200,
                data: Data("Please wait a bit longer between each file search.".utf8),
                headers: ["Content-Type": "text/plain"]
            )
        )
        defer { handle.tearDown() }

        let error = await captureUploadError(
            uploader: makeUploader(for: handle),
            host: .ehentai
        )

        #expect(error == .rateLimited)
    }

    @Test(arguments: [
        (413, ""),
        (415, ""),
        (400, ""),
        (200, "<html><body><p>Unsupported image file format.</p></body></html>")
    ])
    func classifiesRefusedFileResponses(status: Int, body: String) async {
        let handle = makeUploadStub(step: .http(status: status, data: Data(body.utf8)))
        defer { handle.tearDown() }

        let error = await captureUploadError(
            uploader: makeUploader(for: handle),
            host: .ehentai
        )

        #expect(error == .refusedFile)
    }

    @Test
    func classifiesExHentaiEmpty200KokomadeAndBounceRedirectAsLoginRequired() async {
        let emptyExHandle = makeUploadStub(
            step: .http(status: 200, data: Data(), headers: ["Content-Type": "text/html"])
        )
        defer { emptyExHandle.tearDown() }
        let emptyExError = await captureUploadError(
            uploader: makeUploader(for: emptyExHandle),
            host: .exhentai
        )
        #expect(emptyExError == .loginRequired)

        let kokomadeHandle = makeUploadStub(
            step: .http(
                status: 200,
                data: Data("<html><body><img src=\"/img/kokomade.jpg\"></body></html>".utf8)
            )
        )
        defer { kokomadeHandle.tearDown() }
        let kokomadeError = await captureUploadError(
            uploader: makeUploader(for: kokomadeHandle),
            host: .exhentai
        )
        #expect(kokomadeError == .loginRequired)

        let bounceHandle = makeUploadStub(
            step: .redirect(
                status: 302,
                location: "https://forums.e-hentai.org/index.php?act=Login&bounce_login.php"
            )
        )
        defer { bounceHandle.tearDown() }
        let bounceError = await captureUploadError(
            uploader: makeUploader(for: bounceHandle),
            host: .exhentai
        )
        #expect(bounceError == .loginRequired)
    }

    @Test
    func classifiesCloudflareChallenge403() async {
        let handle = makeUploadStub(
            step: .http(status: 403, data: Data(), headers: ["cf-mitigated": "challenge"])
        )
        defer { handle.tearDown() }

        let error = await captureUploadError(
            uploader: makeUploader(for: handle),
            host: .ehentai
        )

        #expect(error == .cloudflareChallengeFailed)
    }

    @Test
    func classifiesIPBan200Response() async {
        let banHTML = "<html><body>Your IP address has been temporarily banned. "
            + "The ban expires in 1 hours and 15 minutes</body></html>"
        let handle = makeUploadStub(step: .http(status: 200, data: Data(banHTML.utf8)))
        defer { handle.tearDown() }

        let error = await captureUploadError(
            uploader: makeUploader(for: handle),
            host: .ehentai
        )

        #expect(error == .ipBanned(.hours(hours: 1, minutes: 15)))
    }

    @Test
    func transportFailureExecutesSingleAttemptWithoutRetry() async {
        let handle = makeUploadStub(step: .transportFailure(.timedOut))
        defer { handle.tearDown() }

        let error = await captureUploadError(
            uploader: makeUploader(for: handle),
            host: .ehentai
        )

        #expect(error == .networkFailed)
        #expect(handle.requests.count == 1)
    }

    @Test(arguments: [
        "https://evil.example/?f_shash=\(sampleHash)",
        "https://e-hentai.org/"
    ])
    func rejectsThirdPartyOrHashlessRedirects(location: String) async {
        let handle = makeUploadStub(step: .redirect(status: 302, location: location))
        defer { handle.tearDown() }

        let error = await captureUploadError(
            uploader: makeUploader(for: handle),
            host: .ehentai
        )

        #expect(error == .networkFailed)
        #expect(handle.requests.count == 1)
    }

    // MARK: - Upload Host Discovery

    @Test(arguments: [
        (
            GalleryHost.ehentai,
            "<html><script>var ulhost = \"https://upld.e-hentai.org/\";</script></html>",
            "https://upld.e-hentai.org/image_lookup.php"
        ),
        (
            GalleryHost.exhentai,
            "<html><script>var ulhost = \"https://upld.exhentai.org/upld/\";</script></html>",
            "https://upld.exhentai.org/upld/image_lookup.php"
        )
    ])
    func uploadHostDiscoveryRequestResolvesDynamicHost(
        host: GalleryHost,
        html: String,
        expectedURL: String
    ) async throws {
        let (session, handle) = makeStubbedSession(
            script: StubScript([host.url: [.http(status: 200, data: Data(html.utf8))]])
        )
        defer {
            session.invalidateAndCancel()
            handle.tearDown()
        }

        let resolved = try await capture { () async throws(AppError) -> URL? in
            try await UploadHostDiscoveryRequest(host: host, urlSession: session).response()
        }
        .get()

        #expect(resolved?.absoluteString == expectedURL)
    }

    // MARK: - Stage 2 Results & Cursor Pagination

    @Test
    func imageSearchResultsRequestParsesGalleriesAndNextCursor() async throws {
        let resultURL = try #require(
            URL(string: "https://e-hentai.org/?f_shash=\(sampleHash)&fs_from=image.jpg")
        )
        let (session, handle) = makeStubbedSession(
            script: StubScript([
                resultURL: [.http(status: 200, data: Self.resultListFixture)],
                Defaults.URL.api(host: .ehentai): [.http(status: 200, data: Self.metadataFixture)]
            ])
        )
        defer {
            session.invalidateAndCancel()
            handle.tearDown()
        }

        let result = try await capture { () async throws(AppError) -> GalleriesResult in
            try await ImageSearchResultsRequest(
                host: .ehentai,
                resultURL: resultURL,
                urlSession: session
            )
            .response()
        }
        .get()

        #expect(result.galleries.count == 1)
        #expect(result.galleries.first?.gid == "123")
        #expect(result.galleries.first?.title == "Image Match Gallery")
        #expect(result.pageNumber.nextCursor == "900")
        #expect(result.pageNumber.hasNextPage())
    }

    @Test
    func imageSearchResultsRequestReturnsEmptyListOnNoHitsPage() async throws {
        let resultURL = try #require(
            URL(string: "https://e-hentai.org/?f_shash=\(sampleHash)&fs_from=image.jpg")
        )
        let noHitsHTML = """
            <html><body>
            <div id="searchbox"><p>Showing galleries with file: <em>image.jpg</em></p></div>
            <p style="text-align:center; font-style:italic; margin-bottom:10px">No hits found</p>
            </body></html>
            """
        let (session, handle) = makeStubbedSession(
            script: StubScript([resultURL: [.http(status: 200, data: Data(noHitsHTML.utf8))]])
        )
        defer {
            session.invalidateAndCancel()
            handle.tearDown()
        }

        let result = try await capture { () async throws(AppError) -> GalleriesResult in
            try await ImageSearchResultsRequest(
                host: .ehentai,
                resultURL: resultURL,
                urlSession: session
            )
            .response()
        }
        .get()

        #expect(result.galleries.isEmpty)
        #expect(!result.pageNumber.hasNextPage())
        #expect(handle.receivedRequests.count == 1)
    }

    @Test
    func moreImageSearchResultsRequestPreservesFileHashAcrossNextCursor() async throws {
        let resultURL = try #require(
            URL(string: "https://exhentai.org/?f_shash=\(sampleHash)&fs_from=image.jpg&next=500")
        )
        let expectedNextURL = URLUtil.moreImageSearchList(baseURL: resultURL, cursor: "900")
        let (session, handle) = makeStubbedSession(
            script: StubScript([
                expectedNextURL: [.http(status: 200, data: Self.resultListFixture)],
                Defaults.URL.api(host: .exhentai): [.http(status: 200, data: Self.metadataFixture)]
            ])
        )
        defer {
            session.invalidateAndCancel()
            handle.tearDown()
        }

        let result = try await capture { () async throws(AppError) -> GalleriesResult in
            try await MoreImageSearchResultsRequest(
                host: .exhentai,
                resultURL: resultURL,
                cursor: "900",
                urlSession: session
            )
            .response()
        }
        .get()

        let request = try #require(handle.receivedRequests.first)
        expectEquivalentURL(request.url, expectedNextURL)
        #expect(result.galleries.count == 1)
    }

    @Test
    func imageSearchResultsRequestMapsLoginRequiredAndNotFound() async throws {
        let resultURL = try #require(
            URL(string: "https://exhentai.org/?f_shash=\(sampleHash)&fs_from=image.jpg")
        )

        let (loginSession, loginHandle) = makeStubbedSession(
            script: StubScript([
                resultURL: [.http(status: 200, data: Data())]
            ])
        )
        defer {
            loginSession.invalidateAndCancel()
            loginHandle.tearDown()
        }
        let loginResult = await capture { () async throws(AppError) -> GalleriesResult in
            try await ImageSearchResultsRequest(
                host: .exhentai,
                resultURL: resultURL,
                urlSession: loginSession
            )
            .response()
        }
        #expect(throws: AppError.loginRequired) { try loginResult.get() }

        let (notFoundSession, notFoundHandle) = makeStubbedSession(
            script: StubScript([
                resultURL: [.http(status: 404, data: Data())]
            ])
        )
        defer {
            notFoundSession.invalidateAndCancel()
            notFoundHandle.tearDown()
        }
        let notFoundResult = await capture { () async throws(AppError) -> GalleriesResult in
            try await ImageSearchResultsRequest(
                host: .exhentai,
                resultURL: resultURL,
                urlSession: notFoundSession
            )
            .response()
        }
        #expect(throws: AppError.listNotFound) { try notFoundResult.get() }
    }

    // MARK: - Helpers

    private static let samplePayload = ImageSearchUploadPayload(
        data: Data([0xFF, 0xD8, 0xFF, 0xD9]),
        filename: "image.jpg",
        mimeType: "image/jpeg"
    )

    private static let metadataFixture = Data("""
        {"gmetadata":[{"gid":123,"token":"token","title":"Image Match Gallery",
        "title_jpn":"","category":"Doujinshi","thumb":"https://example.com/cover.jpg",
        "posted":"1600000000","filecount":"12","rating":"4.0"}]}
        """.utf8)

    private static let resultListFixture = Data(
        """
        <html><body>
        <div id='dms'><select onchange='inline_set=dm_'>
          <option selected='selected'>Compact</option>
        </select></div>
        <div class='searchnav'>
          <a href='https://e-hentai.org/?f_shash=\(sampleHash)&amp;next=900'>Next</a>
        </div>
        <table><tr>
          <td class='gl2c'>
            <div><img src='https://example.com/cover.jpg'></div>
            <div>Doujinshi</div>
            <div onclick='return false'>2026-07-12 10:00</div>
            <div>12 pages</div>
            <div class='ir' style='background-position:0px'></div>
          </td>
          <td class='gl3c glname'>
            <a href='https://e-hentai.org/g/123/token/'><div class='glink'>Image Match Gallery</div></a>
          </td>
        </tr></table>
        </body></html>
        """.utf8
    )

    private func makeUploader(for handle: UploadStubHandle) -> ImageSearchUploader {
        ImageSearchUploader {
            let configuration = URLSessionConfiguration.ephemeral
            configuration.protocolClasses = [ImageSearchStubURLProtocol.self]
            configuration.httpAdditionalHeaders = [
                ImageSearchStubURLProtocol.tokenHeader: handle.token.uuidString
            ]
            return configuration
        }
    }

    private func makeExHentaiSessionCookies() throws -> [HTTPCookie] {
        let pairs = [
            (Defaults.Cookie.ipbMemberId, "12345"),
            (Defaults.Cookie.ipbPassHash, "deadbeef"),
            (Defaults.Cookie.igneous, "cafebabe")
        ]
        return try pairs.map { name, value in
            try #require(
                HTTPCookie(properties: [
                    .domain: "exhentai.org",
                    .path: "/",
                    .name: name,
                    .value: value,
                    .secure: "TRUE"
                ])
            )
        }
    }

    private func collectUploadEvents(
        from stream: AsyncThrowingStream<ImageSearchUploadEvent, any Error>
    ) async throws -> [ImageSearchUploadEvent] {
        var events = [ImageSearchUploadEvent]()
        for try await event in stream {
            events.append(event)
        }
        return events
    }

    private func captureUploadError(
        uploader: ImageSearchUploader,
        host: GalleryHost
    ) async -> ImageSearchError? {
        do {
            for try await _ in uploader.upload(
                payload: Self.samplePayload,
                options: ImageSearchOptions(),
                host: host
            ) {}
            return nil
        } catch let error as ImageSearchError {
            return error
        } catch {
            Issue.record("Unexpected error type: \(error)")
            return nil
        }
    }
}

// MARK: - Isolated Upload Stub Protocol

private enum UploadStubStep: Sendable {
    case redirect(status: Int, location: String, headers: [String: String] = [:])
    case http(status: Int, data: Data, headers: [String: String] = [:])
    case transportFailure(URLError.Code)
    case hang
}

private final class Signal: Sendable {
    private struct State: Sendable {
        var signaled = false
        var waiters = [CheckedContinuation<Void, Never>]()
    }

    private let state = Mutex(State())

    func trigger() {
        let waiters = state.withLock { state -> [CheckedContinuation<Void, Never>] in
            guard !state.signaled else { return [] }
            state.signaled = true
            let pending = state.waiters
            state.waiters.removeAll()
            return pending
        }
        for waiter in waiters {
            waiter.resume()
        }
    }

    func wait() async {
        await withCheckedContinuation { continuation in
            let shouldResume = state.withLock { state -> Bool in
                if state.signaled {
                    return true
                }
                state.waiters.append(continuation)
                return false
            }
            if shouldResume {
                continuation.resume()
            }
        }
    }
}

private final class UploadStubState: Sendable {
    let step: UploadStubStep
    let started = Signal()
    let stopped = Signal()
    private let recordedRequests = Mutex([URLRequest]())

    init(step: UploadStubStep) {
        self.step = step
    }

    var requests: [URLRequest] {
        recordedRequests.withLock({ $0 })
    }

    func record(_ request: URLRequest) {
        recordedRequests.withLock {
            $0.append(request)
        }
        started.trigger()
    }
}

private final class UploadStubHandle: Sendable {
    let token: UUID
    private let stubState: UploadStubState

    init(token: UUID, stubState: UploadStubState) {
        self.token = token
        self.stubState = stubState
    }

    var requests: [URLRequest] {
        stubState.requests
    }

    func waitUntilStarted() async {
        await stubState.started.wait()
    }

    func waitUntilStopped() async {
        await stubState.stopped.wait()
    }

    func tearDown() {
        ImageSearchStubURLProtocol.removeState(for: token)
    }
}

private func makeUploadStub(step: UploadStubStep) -> UploadStubHandle {
    let token = UUID()
    let state = UploadStubState(step: step)
    ImageSearchStubURLProtocol.register(state: state, for: token)
    return UploadStubHandle(token: token, stubState: state)
}

private final class ImageSearchStubURLProtocol: URLProtocol {
    static let tokenHeader = "X-EhPanda-ImageSearch-Stub-Token"
    private static let registry = Mutex<[UUID: UploadStubState]>([:])

    private let activeToken = Mutex<UUID?>(nil)
    private let isStopped = Mutex(false)

    override static func canInit(with request: URLRequest) -> Bool {
        true
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    static func register(state: UploadStubState, for token: UUID) {
        registry.withLock({ $0[token] = state })
    }

    static func removeState(for token: UUID) {
        registry.withLock({ $0[token] = nil })
    }

    override func startLoading() {
        guard let tokenValue = request.value(forHTTPHeaderField: Self.tokenHeader),
              let token = UUID(uuidString: tokenValue),
              let stubState = Self.registry.withLock({ $0[token] })
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }

        activeToken.withLock({ $0 = token })
        var recorded = request
        recorded.setValue(nil, forHTTPHeaderField: Self.tokenHeader)
        if let body = Self.readBody(from: request) {
            recorded.httpBodyStream = nil
            recorded.httpBody = body
        }
        stubState.record(recorded)

        switch stubState.step {
        case .redirect(let status, let location, let headers):
            guard let url = request.url,
                  let resolvedLocation = URL(string: location, relativeTo: url)?.absoluteURL
            else {
                client?.urlProtocol(self, didFailWithError: URLError(.badURL))
                return
            }
            var allHeaders = headers
            allHeaders["Location"] = location
            guard let response = HTTPURLResponse(
                url: url,
                statusCode: status,
                httpVersion: "HTTP/1.1",
                headerFields: allHeaders
            ) else {
                client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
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

        case .http(let status, let data, let headers):
            guard let url = request.url,
                  let response = HTTPURLResponse(
                      url: url,
                      statusCode: status,
                      httpVersion: "HTTP/1.1",
                      headerFields: headers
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

        case .hang:
            break
        }
    }

    override func stopLoading() {
        isStopped.withLock({ $0 = true })
        if let token = activeToken.withLock({ $0 }),
           let stubState = Self.registry.withLock({ $0[token] }) {
            stubState.stopped.trigger()
        }
    }

    private static func readBody(from request: URLRequest) -> Data? {
        if let body = request.httpBody {
            return body
        }
        guard let stream = request.httpBodyStream else {
            return nil
        }
        stream.open()
        defer { stream.close() }

        var body = Data()
        var buffer = [UInt8](repeating: 0, count: 1_024)
        while true {
            let count = stream.read(&buffer, maxLength: buffer.count)
            guard count >= 0 else { return nil }
            guard count > 0 else { return body }
            body.append(contentsOf: buffer.prefix(count))
        }
    }
}
