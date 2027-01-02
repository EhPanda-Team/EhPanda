#if DEBUG
import AppModels
import Foundation
import Synchronization

/// A capture's exact replay: it answers only the URLs its validated fixture lists, with each
/// file's recorded media type and verified bytes, and records every request it cannot answer, so
/// a capture can prove it made no request its fixture could not satisfy.
final class CaptureReplay: Sendable {
    /// One replayed response: a fixture file's verified bytes and its recorded media type.
    struct Response: Equatable, Sendable {
        let data: Data
        let mimeType: String
    }

    private let responses: [String: Response]
    private let answeredRequests = Mutex(Set<String>())
    private let unknownRequests = Mutex([String]())

    init(responses: [String: Response]) {
        self.responses = responses
    }

    /// The listed URLs this replay has answered.
    var answeredURLs: Set<String> {
        answeredRequests.withLock({ $0 })
    }

    /// Requests this replay could not answer, as `METHOD URL` in arrival order.
    var unknownRequestDescriptions: [String] {
        unknownRequests.withLock({ $0 })
    }

    /// The response for a `GET` of exactly a listed URL; any other request is recorded and gets none.
    func response(for request: URLRequest) -> Response? {
        let method = request.httpMethod ?? "GET"
        let url = request.url?.absoluteString ?? ""
        guard method == "GET", let response = responses[url] else {
            unknownRequests.withLock({ $0.append("\(method) \(url)") })
            return nil
        }
        answeredRequests.withLock({ _ = $0.insert(url) })
        return response
    }
}

/// Answers every HTTP(S) request of a UI-test or capture launch, so none reaches the network.
///
/// The UI tests' hermetic fixture directory maps request paths to a few saved pages by prefix, and
/// answers the `gdata` metadata API from a saved response; a capture launch installs its
/// ``CaptureReplay`` instead, and every request it cannot answer fails. A stubbed launch can also name
/// a request log (`EHPANDA_UITEST_REQUEST_LOG`), which gets one `METHOD host path` line for each
/// request the protocol sees, so a UI test can prove which requests a screen made.
///
/// The Report form's requests (a gallery URL with a `report` query) are answered by the launch's
/// ``ReportScenario`` (`EHPANDA_UITEST_REPORT_SCENARIO`), so a UI test can put the form in each C-13 state.
///
/// The reader's pages are served only to a launch that asks for them (`EHPANDA_UITEST_READER_PAGES`). In every
/// other launch no page of a stubbed reader ever loads, which the reader UI tests rely on: they read the page on
/// screen from the number of its failure placeholder.
final class UITestStubURLProtocol: URLProtocol {
    private enum Mode {
        case fixtureDirectory(URL?)
        case replay(CaptureReplay)
    }

    /// How the stub answers the Report form's two requests (18.1-04). Comment reports only: there is no gallery
    /// scenario, and any unknown value is `ready`.
    enum ReportScenario: String, CaseIterable, Sendable {
        /// The form loads at once and a report is sent.
        case ready
        /// The form takes 6 s to load, so the spinner stays long enough for a UI test to read it after the
        /// form opens.
        case slowLoad
        /// A report takes 10 s to be answered, so the sending state lasts long enough for a UI test to check it
        /// and swipe at the sheet, even on a busy simulator.
        case holdSend
        /// A report gets a 503, so the failed alert shows.
        case failSend
        /// The form's page is the site's first step, without the email and details fields.
        case unavailable

        init(launchValue: String?) {
            self = launchValue.flatMap(Self.init(rawValue:)) ?? .ready
        }
    }

    /// How the stub answers Stage 1 image search `POST` uploads (`EHPANDA_UITEST_IMAGE_SEARCH_SCENARIO`).
    enum ImageSearchScenario: String, CaseIterable, Sendable {
        case ready
        case noHits
        case rateLimited
        case refusedFile

        init(launchValue: String?) {
            self = launchValue.flatMap(Self.init(rawValue:)) ?? .ready
        }
    }

    /// How the stub answers `home.php` and `exchange.php?t=gp` image-limit requests (Phase 30).
    enum ImageLimitScenario: String, CaseIterable, Sendable {
        case normal
        case overLimit = "over_limit"
        case ipRestricted = "ip_restricted"
        case insufficient
        case error

        init(launchValue: String?) {
            self = launchValue.flatMap(Self.init(rawValue:)) ?? .normal
        }
    }

    private struct ImageLimitLedger: Sendable {
        var purchased = false
        var errorFailConsumed = false
    }
    /// The stub's answer to a Report form request: a fixture (`nil`: an empty body), a status and a wait.
    struct ReportAnswer: Equatable, Sendable {
        let fixtureName: String?
        let statusCode: Int
        let delay: Duration
    }

    private static let mode = Mutex(Mode.fixtureDirectory(nil))
    /// The request log's file. Each line is written while the lock is held, so lines never interleave.
    private static let requestLog = Mutex<URL?>(nil)
    private static let reportScenario = Mutex(ReportScenario.ready)
    private static let imageSearchScenario = Mutex(ImageSearchScenario.ready)
    private static let servesReaderPages = Mutex(false)
    private static let imageLimitScenario = Mutex(ImageLimitScenario.normal)
    private static let servesReader509 = Mutex(false)
    private static let imageLimitLedger = Mutex(ImageLimitLedger())
    /// Set once the loading system stops this request, so a delayed answer is not delivered after it.
    private let isStopped = Mutex(false)
    /// A Report form answer held for its scenario's wait.
    private let pendingReport = Mutex<PendingReport?>(nil)

    private struct PendingReport: Sendable {
        let statusCode: Int
        let data: Data
        let url: URL
    }

    override static func canInit(with request: URLRequest) -> Bool {
        guard let scheme = request.url?.scheme?.lowercased() else {
            return false
        }
        return scheme == "http" || scheme == "https"
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        Self.logRequest(request)
        guard let url = request.url else {
            finish(statusCode: 404, data: Data(), url: URL(filePath: "/"), mimeType: Self.htmlMIMEType)
            return
        }
        switch Self.mode.withLock({ $0 }) {
        case .fixtureDirectory(let fixtureDirectory):
            loadFixture(url: url, fixtureDirectory: fixtureDirectory)
        case .replay(let replay):
            guard let response = replay.response(for: request) else {
                client?.urlProtocol(self, didFailWithError: URLError(.resourceUnavailable))
                return
            }
            finish(statusCode: 200, data: response.data, url: url, mimeType: response.mimeType)
        }
    }

    override func stopLoading() {
        isStopped.withLock({ $0 = true })
        NSObject.cancelPreviousPerformRequests(withTarget: self)
    }

    static func configure(fixtureDirectory: URL?) {
        mode.withLock {
            $0 = .fixtureDirectory(fixtureDirectory)
        }
    }

    static func configure(replay: CaptureReplay) {
        mode.withLock {
            $0 = .replay(replay)
        }
    }

    /// Names how the Report form's requests are answered.
    static func configure(reportScenario scenario: ReportScenario) {
        reportScenario.withLock {
            $0 = scenario
        }
    }

    /// Names how Stage 1 image search upload requests are answered.
    static func configure(imageSearchScenario scenario: ImageSearchScenario) {
        imageSearchScenario.withLock {
            $0 = scenario
        }
    }

    /// Says whether the multi-page viewer is answered, and with it the reader's pages.
    static func configure(servesReaderPages serves: Bool) {
        servesReaderPages.withLock {
            $0 = serves
        }
    }

    /// Names how `home.php` and `exchange.php?t=gp` are answered and resets per-launch purchase/error state.
    static func configure(imageLimitScenario scenario: ImageLimitScenario) {
        imageLimitScenario.withLock {
            $0 = scenario
        }
        imageLimitLedger.withLock {
            $0 = ImageLimitLedger()
        }
    }

    /// Says whether reader pages serve `509` placeholder bytes until a `reset_imagelimit` POST succeeds.
    static func configure(servesReader509 serves: Bool) {
        servesReader509.withLock {
            $0 = serves
        }
        imageLimitLedger.withLock {
            $0.purchased = false
        }
    }

    /// Names the file each request is appended to; `nil` logs nothing.
    static func configure(requestLog url: URL?) {
        requestLog.withLock {
            $0 = url
        }
    }

    /// Appends `METHOD host path` for `request` to the request log, if one is named. The path carries no
    /// query. A failed write is ignored: the log never changes how a request is answered.
    private static func logRequest(_ request: URLRequest) {
        requestLog.withLock { url in
            guard let url else { return }
            let line = "\(request.httpMethod ?? "GET") \(request.url?.host() ?? "") \(request.url?.path() ?? "")\n"
            do {
                try append(line, to: url)
            } catch {
                // The test reading the log finds the line missing; the app under test carries on.
            }
        }
    }

    private static func append(_ line: String, to url: URL) throws {
        let path = url.path(percentEncoded: false)
        if !FileManager.default.fileExists(atPath: path) {
            FileManager.default.createFile(atPath: path, contents: nil)
        }
        let handle = try FileHandle(forWritingTo: url)
        defer {
            do {
                try handle.close()
            } catch {
                // Closing after a completed write loses nothing the log needs.
            }
        }
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(line.utf8))
    }

    /// The answer to a Report form request under `scenario`, or `nil` when `url` is not one. The form is read with a
    /// `GET` and a report is posted to the same kind of URL (`/g/{gid}/{token}/?report={type}`).
    static func reportAnswer(for url: URL, method: String, scenario: ReportScenario) -> ReportAnswer? {
        let hasReportQuery = URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?.contains(where: { $0.name == "report" }) == true
        guard url.path().hasPrefix("/g/"), hasReportQuery else {
            return nil
        }
        if method == "POST" {
            switch scenario {
            case .failSend:
                return ReportAnswer(fixtureName: nil, statusCode: 503, delay: .zero)
            case .holdSend:
                return ReportAnswer(fixtureName: "ReportSentStub.html", statusCode: 200, delay: .seconds(10))
            case .ready, .slowLoad, .unavailable:
                return ReportAnswer(fixtureName: "ReportSentStub.html", statusCode: 200, delay: .zero)
            }
        }
        switch scenario {
        case .unavailable:
            return ReportAnswer(fixtureName: "ReportUnavailable.html", statusCode: 200, delay: .zero)
        case .slowLoad:
            return ReportAnswer(fixtureName: "ReportOther.html", statusCode: 200, delay: .seconds(6))
        case .ready, .holdSend, .failSend:
            return ReportAnswer(fixtureName: "ReportOther.html", statusCode: 200, delay: .zero)
        }
    }

    /// The fixture answering `url`, or `nil` (a 404). Report form requests are routed before the gallery page
    /// they share a path with.
    static func fixtureName(for url: URL, method: String = "GET", scenario: ReportScenario = .ready) -> String? {
        if let answer = reportAnswer(for: url, method: method, scenario: scenario) {
            return answer.fixtureName
        }
        let path = url.path()
        if path == "/archiver.php" {
            return "GalleryArchive.html"
        }
        if path == "/favorites.php" {
            return libraryFixtureName(next: URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?
                .first(where: { $0.name == "next" })?
                .value)
        }
        if path.hasPrefix("/g/2930572") {
            return "GalleryDetailAlt.html"
        }
        if path.hasPrefix("/g/") {
            return "GalleryDetail.html"
        }
        if path.hasPrefix("/s/") {
            return "GallerySinglePage.html"
        }
        // ExHentai has no toplist page and answers it with 404: Toplists are E-Hentai's (#493).
        if path == "/toplist.php", url.host()?.hasSuffix("exhentai.org") == true {
            return nil
        }
        // All three routes use the same gallery-list parser. Serve populated Home rankings too,
        // so layout and navigation tests exercise gallery rows rather than loading placeholders.
        if path == "/" || path == "/popular" || path == "/toplist.php" {
            return "FrontPageList.html"
        }
        return nil
    }

    /// The Library page for the `next` cursor a request sends, or `nil` (a 404) for a cursor no page gave.
    ///
    /// The first page's Next link leads to a page holding only galleries the first page already listed, under a cursor
    /// of its own, and that cursor leads to the page with the next new gallery. A list reaches it only by following the
    /// site's cursor past a page that added nothing; asking again from its own last gallery gets a 404.
    static func libraryFixtureName(next: String?) -> String? {
        switch next {
        case nil: "LibraryGalleries.html"
        case "1024-1792022400": "LibraryGalleriesRepeat.html"
        case "1020-1792022000": "LibraryGalleriesNext.html"
        default: nil
        }
    }

    private static let htmlMIMEType = "text/html; charset=utf-8"

    /// The host of the images the stub serves itself: the library cover and the reader's numbered pages.
    private static let fixtureHost = "fixtures.ehpanda.invalid"

    /// How many pages the stub's multi-page viewer lists, as many as the saved gallery page says it has.
    private static let stubPageCount = 156

    /// Whether `url` gets the multi-page viewer's page: a viewer URL, in a launch that serves the reader's pages.
    ///
    /// The viewer's page is the reader's only way to a page's key. A launch that does not serve the pages answers
    /// it with a 404, like any page without a fixture, so its reader asks for no image dispatch and no page image,
    /// and every page stays the failure placeholder.
    static func answersMultiPageViewer(
        at url: URL,
        servesReaderPages: Bool,
        servesReader509: Bool = false
    ) -> Bool {
        (servesReaderPages || servesReader509) && url.path().hasPrefix("/mpv/")
    }

    /// The multi-page viewer's page: the key and the image list the reader reads its pages' keys from.
    static func multiPageViewerPage() -> Data {
        let images = (1...stubPageCount).map({ "{\"n\":\"\($0).png\",\"k\":\"stubkey\($0)\"}" })
        let page = """
        <html><body><script type="text/javascript">
        var gid = 3103480;
        var mpvkey = "stubmpvkey";
        var imagelist = [\(images.joined(separator: ","))];
        </script></body></html>
        """
        return Data(page.utf8)
    }

    private func loadFixture(url: URL, fixtureDirectory: URL?) {
        if url.host() == Self.fixtureHost, url.path() == "/library-cover.png", let fixtureDirectory {
            do {
                let data = try Data(contentsOf: fixtureDirectory.appending(path: "LibraryCover.png"))
                finish(statusCode: 200, data: data, url: url, mimeType: "image/png")
            } catch {
                client?.urlProtocol(self, didFailWithError: error)
            }
            return
        }
        if url.host() == Self.fixtureHost,
           url.path().hasPrefix("/page/") || url.path().hasPrefix("/page-limit/") {
            let needs509 = Self.servesReader509.withLock({ $0 })
                && !Self.imageLimitLedger.withLock({ $0.purchased })
            if needs509 {
                loadImageLimit509(url: url, fixtureDirectory: fixtureDirectory)
                return
            }
            let number = Int(url.deletingPathExtension().lastPathComponent) ?? 0
            finish(statusCode: 200, data: Self.pageImage(number: number), url: url, mimeType: "image/png")
            return
        }
        if ImagePlaceholderFingerprint.isImageLimitReachedURL(url) {
            loadImageLimit509(url: url, fixtureDirectory: fixtureDirectory)
            return
        }
        if Self.answersMultiPageViewer(
            at: url,
            servesReaderPages: Self.servesReaderPages.withLock({ $0 }),
            servesReader509: Self.servesReader509.withLock({ $0 })
        ) {
            finish(statusCode: 200, data: Self.multiPageViewerPage(), url: url, mimeType: Self.htmlMIMEType)
            return
        }
        if url.path() == "/home.php" {
            loadImageLimitsHome(url: url, method: request.httpMethod ?? "GET")
            return
        }
        if url.path() == "/exchange.php" {
            loadExchangeBalances(url: url)
            return
        }
        if url.path() == "/api.php" {
            loadGalleryMetadata(url: url, fixtureDirectory: fixtureDirectory)
            return
        }
        if (request.httpMethod ?? "GET") == "POST",
           url.path() == "/image_lookup.php" || url.path() == "/upld/image_lookup.php" {
            loadImageSearchUpload(url: url)
            return
        }
        if url.path() == "/",
           let fShash = URLComponents(url: url, resolvingAgainstBaseURL: false)?
               .queryItems?
               .first(where: { $0.name == "f_shash" })?
               .value,
           fShash == "nohits" {
            let html = #"<html><body><p style="text-align:center; font-style:italic; margin-bottom:10px">"#
                + "No hits found</p></body></html>"
            finish(statusCode: 200, data: Data(html.utf8), url: url, mimeType: Self.htmlMIMEType)
            return
        }
        let scenario = Self.reportScenario.withLock({ $0 })
        if let answer = Self.reportAnswer(for: url, method: request.httpMethod ?? "GET", scenario: scenario) {
            loadReport(answer, url: url, fixtureDirectory: fixtureDirectory)
            return
        }
        guard let fixtureName = Self.fixtureName(for: url), let fixtureDirectory else {
            finish(statusCode: 404, data: Data(), url: url, mimeType: Self.htmlMIMEType)
            return
        }

        do {
            let data = try Data(contentsOf: fixtureDirectory.appending(path: fixtureName))
            finish(statusCode: 200, data: data, url: url, mimeType: Self.htmlMIMEType)
        } catch {
            finish(statusCode: 404, data: Data(), url: url, mimeType: Self.htmlMIMEType)
        }
    }

    /// Answers a Report form request after its scenario's wait, unless the request was stopped meanwhile.
    private func loadReport(_ answer: ReportAnswer, url: URL, fixtureDirectory: URL?) {
        var data = Data()
        if let fixtureName = answer.fixtureName {
            do {
                guard let fixtureDirectory else { throw URLError(.fileDoesNotExist) }
                data = try Data(contentsOf: fixtureDirectory.appending(path: fixtureName))
            } catch {
                finish(statusCode: 404, data: Data(), url: url, mimeType: Self.htmlMIMEType)
                return
            }
        }
        guard answer.delay > .zero else {
            finish(statusCode: answer.statusCode, data: data, url: url, mimeType: Self.htmlMIMEType)
            return
        }
        // The answer waits on this request's own loading thread, whose run loop the loading system keeps
        // running, so nothing crosses threads; `stopLoading` cancels it on the same thread.
        pendingReport.withLock({ $0 = PendingReport(statusCode: answer.statusCode, data: data, url: url) })
        var modes: [RunLoop.Mode] = [.default, .common]
        if let currentMode = RunLoop.current.currentMode, !modes.contains(currentMode) {
            modes.append(currentMode)
        }
        perform(
            #selector(deliverPendingReport),
            with: nil,
            afterDelay: Double(answer.delay.components.seconds),
            inModes: modes
        )
    }

    /// Delivers the held Report form answer, unless the request was stopped meanwhile.
    @objc private func deliverPendingReport() {
        guard !isStopped.withLock({ $0 }), let report = pendingReport.withLock({ $0 }) else { return }
        finish(statusCode: report.statusCode, data: report.data, url: report.url, mimeType: Self.htmlMIMEType)
    }

    /// Answers a `gdata` metadata request from the fixture directory's saved API response, a `votecomment` from the
    /// saved gallery page's comment scores and a `taggallery` with an empty answer. Any other `api.php` method has no
    /// fixture and gets 404, as before.
    private func loadGalleryMetadata(url: URL, fixtureDirectory: URL?) {
        do {
            let pagePrefix = Self.servesReader509.withLock({ $0 }) ? "/page-limit/" : "/page/"
            if let fixtureDirectory, let body = Self.body(of: request),
               let data = try Self.commentVotes.withLock({ votes in
                   try Self.apiAnswer(
                    requestBody: body,
                    fixtureDirectory: fixtureDirectory,
                    commentVotes: &votes,
                    pagePathPrefix: pagePrefix
                   )
               }) {
                finish(statusCode: 200, data: data, url: url, mimeType: "application/json")
                return
            }
            guard let fixtureDirectory, let body = Self.body(of: request),
                  let data = try Self.galleryMetadataResponse(
                    requestBody: body,
                    fixture: Data(contentsOf: fixtureDirectory.appending(path: Self.galleryMetadataFixtureName))
                  )
            else {
                finish(statusCode: 404, data: Data(), url: url, mimeType: Self.htmlMIMEType)
                return
            }
            finish(statusCode: 200, data: data, url: url, mimeType: "application/json")
        } catch {
            finish(statusCode: 404, data: Data(), url: url, mimeType: Self.htmlMIMEType)
        }
    }

    static let galleryMetadataFixtureName = "GalleryMetadata.json"

    /// The site's answer to a `gdata` request body, built from a saved `gmetadata` response: each
    /// requested pair in request order, with the API's error entry for a gid the fixture lacks or a
    /// token that doesn't match. `nil` when the body isn't a `gdata` request; throws when either
    /// body isn't JSON.
    static func galleryMetadataResponse(requestBody: Data, fixture: Data) throws -> Data? {
        guard let request = try JSONSerialization.jsonObject(with: requestBody) as? [String: Any],
              request["method"] as? String == "gdata",
              let pairs = request["gidlist"] as? [[Any]],
              let saved = try JSONSerialization.jsonObject(with: fixture) as? [String: Any],
              let entries = saved["gmetadata"] as? [[String: Any]]
        else { return nil }
        let entriesByGID = Dictionary(
            entries.compactMap { entry in (entry["gid"] as? Int).map({ ($0, entry) }) },
            uniquingKeysWith: { first, _ in first }
        )
        var metadata = [[String: Any]]()
        for pair in pairs {
            guard let gid = pair.first as? Int else { return nil }
            if let entry = entriesByGID[gid], entry["token"] as? String == pair.dropFirst().first as? String {
                metadata.append(entry)
            } else {
                metadata.append(["gid": gid, "error": "Key missing, or incorrect key provided."])
            }
        }
        return try JSONSerialization.data(withJSONObject: ["gmetadata": metadata], options: [.sortedKeys])
    }

    /// The votes the stub has accepted in this launch, by comment ID: `1` up, `-1` down. A comment with no entry has
    /// no vote, so a vote request is answered from what the stub has been sent, never from the live site.
    private static let commentVotes = Mutex([Int: Int]())

    /// The stub's answer to a `votecomment`, `taggallery` or `imagedispatch` request, or `nil` for any other method.
    /// An image dispatch names the numbered page image the stub serves itself. A comment vote
    /// is answered as the site answers it: the same direction again withdraws the vote, another direction replaces
    /// it, and the score is the saved page's score for the comment plus the vote now held.
    ///
    /// `commentVotes` is the ledger the vote is held in (by comment ID, `1` up, `-1` down). The caller owns it: a
    /// launch keeps one for its whole life, and a unit test keeps its own, so cases sharing a test process, or
    /// repeating in it, never see one another's votes.
    static func apiAnswer(
        requestBody: Data,
        fixtureDirectory: URL,
        commentVotes: inout [Int: Int],
        pagePathPrefix: String = "/page/"
    ) throws -> Data? {
        guard let request = try JSONSerialization.jsonObject(with: requestBody) as? [String: Any],
              let method = request["method"] as? String
        else { return nil }
        switch method {
        case "taggallery":
            return Data("{}".utf8)
        case "imagedispatch":
            let page = request["page"] as? Int ?? 0
            return try JSONSerialization.data(
                withJSONObject: ["i": "https://\(fixtureHost)\(pagePathPrefix)\(page).png", "s": "1"],
                options: [.sortedKeys]
            )
        case "votecomment":
            guard let commentID = request["comment_id"] as? Int,
                  let direction = request["comment_vote"] as? Int
            else { return nil }
            let page = try String(
                contentsOf: fixtureDirectory.appending(path: "GalleryDetail.html"),
                encoding: .utf8
            )
            let vote = commentVotes[commentID] == direction ? 0 : direction
            commentVotes[commentID] = vote == 0 ? nil : vote
            let score = savedCommentScore(commentID: commentID, in: page) + vote
            return try JSONSerialization.data(
                withJSONObject: ["comment_id": commentID, "comment_score": score, "comment_vote": vote],
                options: [.sortedKeys]
            )
        default:
            return nil
        }
    }

    /// The score the saved gallery page prints for a comment (`id="comment_score_<ID>"`), or 0.
    private static func savedCommentScore(commentID: Int, in page: String) -> Int {
        guard let marker = page.range(of: "id=\"comment_score_\(commentID)\""),
              let open = page[marker.upperBound...].firstIndex(of: ">"),
              let close = page[open...].firstIndex(of: "<")
        else { return 0 }
        let text = page[page.index(after: open)..<close].trimmingCharacters(in: .whitespaces)
        return Int(text.replacing("+", with: "")) ?? 0
    }

    /// A URL session hands a protocol its POST body as a stream rather than as `httpBody`.
    private static func body(of request: URLRequest) -> Data? {
        if let body = request.httpBody {
            return body
        }
        guard let stream = request.httpBodyStream else {
            return nil
        }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            guard count > 0 else {
                break
            }
            data.append(contentsOf: buffer.prefix(count))
        }
        return data
    }

    private func loadImageSearchUpload(url: URL) {
        let scenario = Self.imageSearchScenario.withLock({ $0 })
        let redirectHost = url.host()?.lowercased().contains("exhentai") == true
            ? "exhentai.org"
            : "e-hentai.org"
        switch scenario {
        case .ready:
            finish(
                statusCode: 302,
                data: Data(),
                url: url,
                mimeType: Self.htmlMIMEType,
                extraHeaders: ["Location": "https://\(redirectHost)/?f_shash=stubshash&fs_from=image.jpg"]
            )
        case .noHits:
            finish(
                statusCode: 302,
                data: Data(),
                url: url,
                mimeType: Self.htmlMIMEType,
                extraHeaders: ["Location": "https://\(redirectHost)/?f_shash=nohits&fs_from=image.jpg"]
            )
        case .rateLimited:
            let html = "<html><body>Please wait a bit longer between each file search.</body></html>"
            finish(statusCode: 200, data: Data(html.utf8), url: url, mimeType: Self.htmlMIMEType)
        case .refusedFile:
            let html = "<html><body>Invalid or corrupted image file.</body></html>"
            finish(statusCode: 200, data: Data(html.utf8), url: url, mimeType: Self.htmlMIMEType)
        }
    }

    private func finish(
        statusCode: Int,
        data: Data,
        url: URL,
        mimeType: String,
        extraHeaders: [String: String] = [:]
    ) {
        var headers = ["Content-Type": mimeType, "Content-Length": String(data.count)]
        for (key, value) in extraHeaders {
            headers[key] = value
        }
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
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    private func loadImageLimit509(url: URL, fixtureDirectory: URL?) {
        guard let fixtureDirectory else {
            finish(statusCode: 404, data: Data(), url: url, mimeType: Self.htmlMIMEType)
            return
        }
        do {
            let data = try Data(contentsOf: fixtureDirectory.appending(path: "ImageLimit509.gif"))
            finish(statusCode: 200, data: data, url: url, mimeType: "image/gif")
        } catch {
            finish(statusCode: 404, data: Data(), url: url, mimeType: Self.htmlMIMEType)
        }
    }

    private func loadImageLimitsHome(url: URL, method: String) {
        let scenario = Self.imageLimitScenario.withLock({ $0 })
        if method == "POST" {
            let bodyString = Self.body(of: request).flatMap({ String(data: $0, encoding: .utf8) }) ?? ""
            if bodyString.contains("reset_imagelimit") {
                Self.imageLimitLedger.withLock({ $0.purchased = true })
            }
            let purchased = Self.imageLimitLedger.withLock({ $0.purchased })
            let html = Self.imageLimitsHomeHTML(scenario: scenario, purchased: purchased)
            finish(statusCode: 200, data: Data(html.utf8), url: url, mimeType: Self.htmlMIMEType)
            return
        }
        if scenario == .error {
            let shouldFail = Self.imageLimitLedger.withLock { ledger -> Bool in
                guard !ledger.errorFailConsumed else { return false }
                ledger.errorFailConsumed = true
                return true
            }
            if shouldFail {
                finish(statusCode: 503, data: Data(), url: url, mimeType: Self.htmlMIMEType)
                return
            }
        }
        let purchased = Self.imageLimitLedger.withLock({ $0.purchased })
        let html = Self.imageLimitsHomeHTML(scenario: scenario, purchased: purchased)
        finish(statusCode: 200, data: Data(html.utf8), url: url, mimeType: Self.htmlMIMEType)
    }

    private func loadExchangeBalances(url: URL) {
        let scenario = Self.imageLimitScenario.withLock({ $0 })
        let purchased = Self.imageLimitLedger.withLock({ $0.purchased })
        let html = Self.exchangeGPHTML(scenario: scenario, purchased: purchased)
        finish(statusCode: 200, data: Data(html.utf8), url: url, mimeType: Self.htmlMIMEType)
    }

    static func imageLimitsHomeHTML(scenario: ImageLimitScenario, purchased: Bool) -> String {
        let homeboxBody: String
        switch (scenario, purchased) {
        case (.ipRestricted, false):
            homeboxBody = """
            <p>Image limits are currently tracked by IP address (<strong>198.51.100.1</strong>).</p>
            <p>Your IP address is currently restricted. You can unlock 24-hour viewing by spending \
            <strong>2,000</strong> GP.</p>
            <form action="" method="post">
              <p><input type="submit" name="reset_imagelimit" value="24-Hour Unlock" style="width:140px" /></p>
            </form>
            """
        case (.ipRestricted, true):
            homeboxBody = """
            <p>Image limits are currently tracked by IP address (<strong>198.51.100.1</strong>).</p>
            <p>Your IP address is currently unrestricted.</p>
            """
        case (.overLimit, false), (.insufficient, false):
            homeboxBody = """
            <p>You are currently at <strong>5,120</strong> towards your account limit of <strong>5,000</strong>.</p>
            <p>You can reset your image quota by spending <strong>5,120</strong> GP.</p>
            <form action="" method="post">
              <p><input type="submit" name="reset_imagelimit" value="Reset Quota" style="width:120px" /></p>
            </form>
            """
        case (.normal, false), (.error, false):
            homeboxBody = """
            <p>You are currently at <strong>1,240</strong> towards your account limit of <strong>5,000</strong>.</p>
            <p>You can reset your image quota by spending <strong>1,240</strong> GP.</p>
            <form action="" method="post">
              <p><input type="submit" name="reset_imagelimit" value="Reset Quota" style="width:120px" /></p>
            </form>
            """
        case (_, true):
            homeboxBody = """
            <p>You are currently at <strong>0</strong> towards your account limit of <strong>5,000</strong>.</p>
            <p>You can reset your image quota by spending <strong>0</strong> GP.</p>
            <form action="" method="post">
              <p><input type="submit" name="reset_imagelimit" value="Reset Quota" disabled="disabled" /></p>
            </form>
            """
        }
        return """
        <!DOCTYPE html>
        <html lang="en">
        <head><title>E-Hentai Galleries - Home</title></head>
        <body>
        <div class="stuffbox">
          <h2>Image Limits</h2>
          <div class="homebox">
            \(homeboxBody)
          </div>
        </div>
        </body>
        </html>
        """
    }

    static func exchangeGPHTML(scenario: ImageLimitScenario, purchased: Bool) -> String {
        let creditsText: String
        let kGPText: String
        switch (scenario, purchased) {
        case (.insufficient, _):
            creditsText = "100 Credits"
            kGPText = "0.500 kGP"
        case (.overLimit, true):
            creditsText = "42,000 Credits"
            kGPText = "119.880 kGP"
        case (.ipRestricted, true):
            creditsText = "42,000 Credits"
            kGPText = "123.000 kGP"
        case (.normal, true), (.error, true):
            creditsText = "42,000 Credits"
            kGPText = "123.760 kGP"
        case (_, false):
            creditsText = "42,000 Credits"
            kGPText = "125.000 kGP"
        }
        return """
        <!DOCTYPE html>
        <html lang="en">
        <head><title>The GP Exchange - E-Hentai Galleries</title></head>
        <body>
        <div class="stuffbox">
          <h1>The GP Exchange</h1>
          <div class="outer">
            <div>
              <h2>Buy GP</h2>
              <div style="margin-top:5px; font-weight:bold">Available: \(creditsText)</div>
            </div>
            <div>
              <h2>Sell GP</h2>
              <div style="margin-top:5px; font-weight:bold">Available: \(kGPText)</div>
            </div>
          </div>
        </div>
        </body>
        </html>
        """
    }
}
#endif
