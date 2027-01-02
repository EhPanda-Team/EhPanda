public import AppModels
import AppTools
public import Foundation
import Kanna
import ParserFeature
import Synchronization

/// Discovers the site's File Search upload endpoint dynamically from `var ulhost = "...";`.
public struct UploadHostDiscoveryRequest: Request {
    public init(
        host: GalleryHost,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let urlSession: URLSession

    public func response() async throws(AppError) -> URL? {
        let (data, response) = try await fetch(URLRequest(url: host.url), in: urlSession)
        try requireSuccessStatus(response, listPage: data)
        do {
            let document = try htmlDocument(data: data)
            return Parser.parseUploadHost(doc: document, for: host)
        } catch {
            throw mapAppError(error: error)
        }
    }
}

/// Stage 1 reverse image search upload transport running on an isolated ephemeral `URLSession`.
///
/// Bypasses `URLSession.shared` (`DFURLProtocol`) so uploads stream with real `didSendBodyData`
/// progress, cancel immediately on Swift task cancellation, execute once (`attempts == 1`), and
/// capture `3xx` `Location` redirects carrying `f_shash` without auto-following HTML.
public struct ImageSearchUploader: Sendable {
    public typealias ConfigurationFactory = @Sendable () -> URLSessionConfiguration

    private let configurationFactory: ConfigurationFactory

    public init(
        configurationFactory: @escaping ConfigurationFactory = { Self.defaultConfiguration() }
    ) {
        self.configurationFactory = configurationFactory
    }

    public static func defaultConfiguration() -> URLSessionConfiguration {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.urlCache = nil
        return configuration
    }

    public func upload(
        payload: ImageSearchUploadPayload,
        options: ImageSearchOptions,
        host: GalleryHost,
        endpointURL: URL? = nil,
        cookies: [HTTPCookie] = []
    ) -> AsyncThrowingStream<ImageSearchUploadEvent, any Error> {
        let targetURL = endpointURL ?? host.defaultImageLookupURL
        let configuration = configurationFactory()
        let form = MultipartFormData.imageSearch(payload: payload, options: options)
        let bodyData = form.finalize()

        var request = URLRequest(url: targetURL)
        request.httpMethod = "POST"
        request.setValue(form.contentTypeHeader, forHTTPHeaderField: "Content-Type")
        let origin = host.url.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        request.setValue(origin, forHTTPHeaderField: "Origin")
        request.setValue(host.url.absoluteString, forHTTPHeaderField: "Referer")
        request.httpShouldHandleCookies = false
        if !cookies.isEmpty {
            for (field, value) in HTTPCookie.requestHeaderFields(with: cookies) {
                request.setValue(value, forHTTPHeaderField: field)
            }
        }

        return AsyncThrowingStream { continuation in
            if Task.isCancelled {
                continuation.finish()
                return
            }

            let delegate = ImageSearchUploadDelegate(
                host: host,
                endpointURL: targetURL,
                continuation: continuation
            )
            let session = URLSession(
                configuration: configuration,
                delegate: delegate,
                delegateQueue: nil
            )
            let task = session.uploadTask(with: request, from: bodyData)

            continuation.onTermination = { _ in
                delegate.markCancelled()
                task.cancel()
                session.invalidateAndCancel()
            }
            task.resume()
        }
    }
}

final class ImageSearchUploadDelegate: NSObject, URLSessionTaskDelegate, URLSessionDataDelegate {
    private static let maxResponseBodyBytes = 256 * 1024

    private struct State: Sendable {
        var lastProgress: Double = -1
        var redirectURL: URL?
        var redirectError: ImageSearchError?
        var responseData = Data()
        var isCancelled = false
        var isFinished = false
    }

    private struct CompletionSnapshot: Sendable {
        let isCancelled: Bool
        let lastProgress: Double
        let redirectURL: URL?
        let redirectError: ImageSearchError?
        let responseData: Data
    }

    private let host: GalleryHost
    private let endpointURL: URL
    private let continuation: AsyncThrowingStream<ImageSearchUploadEvent, any Error>.Continuation
    private let state = Mutex(State())

    init(
        host: GalleryHost,
        endpointURL: URL,
        continuation: AsyncThrowingStream<ImageSearchUploadEvent, any Error>.Continuation
    ) {
        self.host = host
        self.endpointURL = endpointURL
        self.continuation = continuation
        super.init()
    }

    func markCancelled() {
        let shouldFinish = state.withLock { state -> Bool in
            state.isCancelled = true
            guard !state.isFinished else { return false }
            state.isFinished = true
            return true
        }
        if shouldFinish {
            continuation.finish()
        }
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didSendBodyData bytesSent: Int64,
        totalBytesSent: Int64,
        totalBytesExpectedToSend: Int64
    ) {
        guard totalBytesExpectedToSend > 0 else { return }
        let rawFraction = Double(totalBytesSent) / Double(totalBytesExpectedToSend)
        let clamped = min(max(rawFraction, 0), 1)
        let emittedProgress = state.withLock { state -> Double? in
            guard !state.isCancelled, !state.isFinished else { return nil }
            guard clamped > state.lastProgress else { return nil }
            state.lastProgress = clamped
            return clamped
        }
        if let emittedProgress {
            continuation.yield(.progress(emittedProgress))
        }
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        let outcome = classifyRedirect(
            locationHeader: response.value(forHTTPHeaderField: "Location"),
            fallbackURL: request.url
        )
        state.withLock { state in
            guard !state.isCancelled, !state.isFinished else { return }
            switch outcome {
            case .success(let normalizedURL):
                state.redirectURL = normalizedURL
            case .failure(let error):
                state.redirectError = error
            }
        }
        completionHandler(nil)
    }

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive data: Data
    ) {
        state.withLock { state in
            guard !state.isCancelled, !state.isFinished else { return }
            let remaining = Self.maxResponseBodyBytes - state.responseData.count
            guard remaining > 0 else { return }
            state.responseData.append(data.prefix(remaining))
        }
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: (any Error)?
    ) {
        session.finishTasksAndInvalidate()

        if let urlError = error as? URLError, urlError.code == .cancelled {
            let shouldFinish = state.withLock { state -> Bool in
                guard !state.isFinished else { return false }
                state.isFinished = true
                return true
            }
            if shouldFinish {
                continuation.finish()
            }
            return
        }

        let snapshot = state.withLock { state -> CompletionSnapshot? in
            guard !state.isFinished else { return nil }
            state.isFinished = true
            return CompletionSnapshot(
                isCancelled: state.isCancelled,
                lastProgress: state.lastProgress,
                redirectURL: state.redirectURL,
                redirectError: state.redirectError,
                responseData: state.responseData
            )
        }
        guard let snapshot else { return }

        if snapshot.isCancelled {
            continuation.finish()
            return
        }
        if let redirectError = snapshot.redirectError {
            continuation.finish(throwing: redirectError)
            return
        }
        if let redirectURL = snapshot.redirectURL {
            finishWithCompletedRedirect(redirectURL, lastProgress: snapshot.lastProgress)
            return
        }
        if error != nil {
            continuation.finish(throwing: ImageSearchError.networkFailed)
            return
        }
        guard let httpResponse = task.response as? HTTPURLResponse else {
            continuation.finish(throwing: ImageSearchError.networkFailed)
            return
        }
        if isCloudflareChallenge(httpResponse) {
            continuation.finish(throwing: ImageSearchError.cloudflareChallengeFailed)
            return
        }
        switch httpResponse.statusCode {
        case 300..<400:
            switch classifyRedirect(
                locationHeader: httpResponse.value(forHTTPHeaderField: "Location"),
                fallbackURL: nil
            ) {
            case .success(let normalizedURL):
                finishWithCompletedRedirect(normalizedURL, lastProgress: snapshot.lastProgress)
            case .failure(let redirectFailure):
                continuation.finish(throwing: redirectFailure)
            }
        case 400, 413, 415:
            continuation.finish(throwing: ImageSearchError.refusedFile)
        case 200:
            let classified = classifyOKResponse(data: snapshot.responseData, response: httpResponse)
            continuation.finish(throwing: classified)
        default:
            continuation.finish(throwing: ImageSearchError.networkFailed)
        }
    }

    private func finishWithCompletedRedirect(_ redirectURL: URL, lastProgress: Double) {
        if lastProgress < 1 {
            continuation.yield(.progress(1))
        }
        continuation.yield(.completed(redirectURL))
        continuation.finish()
    }

    private func classifyRedirect(
        locationHeader: String?,
        fallbackURL: URL?
    ) -> Result<URL, ImageSearchError> {
        let resolvedURL: URL?
        if let rawLocation = locationHeader?.trimmingCharacters(in: .whitespacesAndNewlines),
           !rawLocation.isEmpty {
            resolvedURL = URL(string: rawLocation, relativeTo: endpointURL)?.absoluteURL
        } else {
            resolvedURL = fallbackURL
        }
        guard let resolvedURL else {
            return .failure(.networkFailed)
        }
        if resolvedURL.absoluteString.lowercased().contains("bounce_login.php") {
            return .failure(.loginRequired)
        }
        guard var components = URLComponents(url: resolvedURL, resolvingAgainstBaseURL: false),
              let redirectHost = components.host?.lowercased(),
              isSameHostFamily(redirectHost, for: host),
              let queryItems = components.queryItems,
              queryItems.contains(where: {
                  $0.name == Defaults.URL.Component.Key.fShash.rawValue
                      && !($0.value ?? "").isEmpty
              })
        else {
            return .failure(.networkFailed)
        }
        if let hostComponents = URLComponents(url: host.url, resolvingAgainstBaseURL: false) {
            components.scheme = hostComponents.scheme
            components.host = hostComponents.host
        }
        guard let normalizedURL = components.url else {
            return .failure(.networkFailed)
        }
        return .success(normalizedURL)
    }

    private func classifyOKResponse(data: Data, response: HTTPURLResponse) -> ImageSearchError {
        if host == .exhentai && data.isEmpty {
            return .loginRequired
        }
        if !data.isEmpty,
           let document = parsedHTMLDocument(from: data),
           let docError = Parser.parseResponseError(doc: document),
           let mapped = mapSiteError(docError) {
            return mapped
        }
        let content = String(data: data.utf8InvalidCharactersRipped, encoding: .utf8) ?? ""
        if let contentError = Parser.parseResponseError(content: content),
           let mapped = mapSiteError(contentError) {
            return mapped
        }
        let normalized = content.lowercased()
        if normalized.contains("please wait a bit longer between each file search")
            || normalized.contains("wait a bit longer") {
            return .rateLimited
        }
        if host == .exhentai {
            let headers = response.allHeaderFields as? [String: String] ?? [:]
            let responseCookies = HTTPCookie.cookies(withResponseHeaderFields: headers, for: endpointURL)
            let hasYay = responseCookies.contains {
                $0.name == Defaults.Cookie.yay && !$0.value.isEmpty
            }
            let hasValidIgneous = responseCookies.contains {
                $0.name == Defaults.Cookie.igneous
                    && !$0.value.isEmpty
                    && $0.value != Defaults.Cookie.mystery
            }
            if hasYay && !hasValidIgneous {
                return .loginRequired
            }
        }
        return .refusedFile
    }

    private func parsedHTMLDocument(from data: Data) -> (any HTMLDocument)? {
        do {
            return try Kanna.HTML(html: data, encoding: .utf8)
        } catch {
            return nil
        }
    }

    private func mapSiteError(_ error: AppError) -> ImageSearchError? {
        switch error {
        case .loginRequired:
            return .loginRequired
        case .ipBanned(let interval):
            return .ipBanned(interval)
        default:
            return nil
        }
    }

    private func isSameHostFamily(_ candidateHost: String, for host: GalleryHost) -> Bool {
        let expectedDomain: String
        switch host {
        case .ehentai:
            expectedDomain = "e-hentai.org"
        case .exhentai:
            expectedDomain = "exhentai.org"
        }
        return candidateHost == expectedDomain || candidateHost.hasSuffix("." + expectedDomain)
    }
}

/// Stage 2 first-page fetch for an image search result URL (`?f_shash=...`).
public struct ImageSearchResultsRequest: Request {
    public init(
        host: GalleryHost,
        resultURL: URL,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.resultURL = resultURL
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let resultURL: URL
    public let urlSession: URLSession

    public func response() async throws(AppError) -> GalleriesResult {
        try await fetchImageSearchResults(host: host, url: resultURL, in: urlSession)
    }
}

/// Stage 2 cursor-paginated fetch preserving `f_shash` across `next=<cursor>` pages.
public struct MoreImageSearchResultsRequest: Request {
    public init(
        host: GalleryHost,
        resultURL: URL,
        cursor: String,
        urlSession: URLSession = .shared
    ) {
        self.host = host
        self.resultURL = resultURL
        self.cursor = cursor
        self.urlSession = urlSession
    }
    public let host: GalleryHost
    public let resultURL: URL
    public let cursor: String
    public let urlSession: URLSession

    public func response() async throws(AppError) -> GalleriesResult {
        let url = URLUtil.moreImageSearchList(baseURL: resultURL, cursor: cursor)
        return try await fetchImageSearchResults(host: host, url: url, in: urlSession)
    }
}

extension Request {
    fileprivate func fetchImageSearchResults(
        host: GalleryHost,
        url: URL,
        in session: URLSession
    ) async throws(AppError) -> GalleriesResult {
        let (data, response) = try await fetch(URLRequest(url: url), in: session)
        try requireSuccessStatus(response, listPage: data)
        if host == .exhentai && data.isEmpty {
            throw AppError.loginRequired
        }
        do {
            let document = try htmlDocument(data: data)
            let galleries = try await galleriesWithTitles(doc: document, host: host, in: session)
            return try parseResponse(doc: document) {
                GalleriesResult(
                    pageNumber: Parser.parsePageNum(doc: $0),
                    dateSeekNavigation: Parser.parseDateSeekNavigation(doc: $0, host: host.url),
                    galleries: galleries
                )
            }
        } catch {
            throw mapAppError(error: error)
        }
    }
}
