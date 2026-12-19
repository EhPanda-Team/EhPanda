import AppModels
import ComposableArchitecture
import FavoritesClient
import Foundation
import NetworkingFeature
import Sharing
import Synchronization
import Testing

struct FavoritesClientTests {
    private static let addSuccessHTML = Data(
        "<html><body><script>window.opener.document.getElementById(\"favoritelink\").innerHTML = \"Favorites 4\"; "
            .appending("window.close();</script></body></html>")
            .utf8
    )

    private static let populatedFavoritesHTML = Data(
        "<html><body><form id=\"favform\"><select id=\"favsel\"></select></form></body></html>".utf8
    )

    private static var emptyFavoritesHTML: Data {
        let boxes = (0...9).map { index in
            "<div class=\"fp\" onclick=\"document.location='https://e-hentai.org/favorites.php?favcat=\(index)'\">"
                + "Favorites \(index)</div>"
        }
        .joined()
        return Data("<html><body>\(boxes)<p>No favorites found.</p></body></html>".utf8)
    }

    // MARK: Live Client

    @Test
    func liveAddFavoritePostsOrderedFieldsAndValidatesCompletionHTML() async throws {
        let successStub = makeStubbedSession(responses: [.http(status: 200, data: Self.addSuccessHTML)])
        defer { successStub.tearDown() }

        let client = FavoritesClient.live(urlSession: successStub.session)
        try await client.addFavorite(.ehentai, "101", "abc123", 4)

        let request = try #require(successStub.receivedRequests.first)
        let components = try #require(request.url.flatMap({ URLComponents(url: $0, resolvingAgainstBaseURL: false) }))
        #expect(successStub.receivedRequests.count == 1)
        #expect(components.scheme == "https")
        #expect(components.host == "e-hentai.org")
        #expect(components.path == "/gallerypopups.php")
        #expect(
            Set(components.queryItems ?? []) == Set([
                URLQueryItem(name: "gid", value: "101"),
                URLQueryItem(name: "t", value: "abc123"),
                URLQueryItem(name: "act", value: "addfav")
            ])
        )
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/x-www-form-urlencoded")
        #expect(
            request.httpBody.flatMap({ String(data: $0, encoding: .utf8) })
                == "favcat=4&favnote=&apply=Add%20to%20Favorites&update=1"
        )

        let emptyStub = makeStubbedSession(responses: [.http(status: 200, data: Data())])
        defer { emptyStub.tearDown() }
        let failingClient = FavoritesClient.live(urlSession: emptyStub.session)

        await #expect(throws: AppError.parseFailed) {
            try await failingClient.addFavorite(.ehentai, "101", "abc123", 4)
        }
        #expect(emptyStub.receivedRequests.count == 1)
    }

    @Test
    func liveMoveFavoritesSupportsSingleAndBatchGIDsWithSingleAttempt() async throws {
        let expectedURL = "https://e-hentai.org/favorites.php"
        let successStub = makeStubbedSession(responses: [
            .http(status: 200, data: Self.populatedFavoritesHTML),
            .http(status: 200, data: Self.populatedFavoritesHTML)
        ])
        defer { successStub.tearDown() }

        let client = FavoritesClient.live(urlSession: successStub.session)
        try await client.moveFavorite(host: .ehentai, gid: "101", to: 2)
        try await client.moveFavorites(.ehentai, ["101", "202"], 5)

        let requests = successStub.receivedRequests
        #expect(requests.count == 2)
        #expect(requests.allSatisfy({ $0.url?.absoluteString == expectedURL && $0.httpMethod == "POST" }))
        #expect(
            requests.first?.httpBody.flatMap({ String(data: $0, encoding: .utf8) })
                == "ddact=fav2&modifygids%5B%5D=101&apply=Apply"
        )
        #expect(
            requests.last?.httpBody.flatMap({ String(data: $0, encoding: .utf8) })
                == "ddact=fav5&modifygids%5B%5D=101&modifygids%5B%5D=202&apply=Apply"
        )

        let status503Stub = makeStubbedSession(responses: [
            .http(status: 503, data: Data()),
            .http(status: 200, data: Self.populatedFavoritesHTML)
        ])
        defer { status503Stub.tearDown() }
        await #expect(throws: AppError.networkingFailed) {
            try await FavoritesClient.live(urlSession: status503Stub.session)
                .moveFavorites(.ehentai, ["101"], 2)
        }
        #expect(status503Stub.receivedRequests.count == 1)

        let transportStub = makeStubbedSession(responses: [
            .transportFailure(.networkConnectionLost),
            .http(status: 200, data: Self.populatedFavoritesHTML)
        ])
        defer { transportStub.tearDown() }
        await #expect(throws: AppError.networkingFailed) {
            try await FavoritesClient.live(urlSession: transportStub.session)
                .moveFavorites(.ehentai, ["101"], 2)
        }
        #expect(transportStub.receivedRequests.count == 1)
    }

    @Test
    func liveRemoveFavoritesSupportsSingleAndBatchAndEmptyFavoritesResponse() async throws {
        let expectedURL = "https://e-hentai.org/favorites.php"
        let successStub = makeStubbedSession(responses: [
            .http(status: 200, data: Self.emptyFavoritesHTML),
            .http(status: 200, data: Self.emptyFavoritesHTML)
        ])
        defer { successStub.tearDown() }

        let client = FavoritesClient.live(urlSession: successStub.session)
        try await client.removeFavorite(host: .ehentai, gid: "202")
        try await client.removeFavorites(.ehentai, ["101", "202"])

        let requests = successStub.receivedRequests
        #expect(requests.count == 2)
        #expect(requests.allSatisfy({ $0.url?.absoluteString == expectedURL && $0.httpMethod == "POST" }))
        #expect(
            requests.first?.httpBody.flatMap({ String(data: $0, encoding: .utf8) })
                == "ddact=delete&modifygids%5B%5D=202&apply=Apply"
        )
        #expect(
            requests.last?.httpBody.flatMap({ String(data: $0, encoding: .utf8) })
                == "ddact=delete&modifygids%5B%5D=101&modifygids%5B%5D=202&apply=Apply"
        )

        let loginWall = Data("<html><body><img src=\"https://exhentai.org/img/kokomade.jpg\" /></body></html>".utf8)
        let loginStub = makeStubbedSession(responses: [.http(status: 200, data: loginWall)])
        defer { loginStub.tearDown() }

        await #expect(throws: AppError.loginRequired) {
            try await FavoritesClient.live(urlSession: loginStub.session)
                .removeFavorite(host: .ehentai, gid: "202")
        }
        #expect(loginStub.receivedRequests.count == 1)
    }

    // MARK: Helpers & Test Doubles

    @Test
    func singleItemHelpersForwardSingleGIDToBatchClosures() async throws {
        struct MoveCall: Equatable, Sendable {
            let host: GalleryHost
            let gids: [String]
            let favIndex: Int
        }
        struct RemoveCall: Equatable, Sendable {
            let host: GalleryHost
            let gids: [String]
        }

        let moveCalls = Mutex<[MoveCall]>([])
        let removeCalls = Mutex<[RemoveCall]>([])

        var client = FavoritesClient.unimplemented
        client.moveFavorites = { host, gids, favIndex in
            moveCalls.withLock({ $0.append(MoveCall(host: host, gids: gids, favIndex: favIndex)) })
        }
        client.removeFavorites = { host, gids in
            removeCalls.withLock({ $0.append(RemoveCall(host: host, gids: gids)) })
        }

        try await client.moveFavorite(host: .exhentai, gid: "42", to: 7)
        try await client.removeFavorite(host: .ehentai, gid: "42")

        #expect(moveCalls.withLock({ $0 }) == [MoveCall(host: .exhentai, gids: ["42"], favIndex: 7)])
        #expect(removeCalls.withLock({ $0 }) == [RemoveCall(host: .ehentai, gids: ["42"])])
    }

    @Test
    func noopSucceedsAndFailingThrowsConfiguredErrorAndDependencyInjects() async throws {
        try await FavoritesClient.noop.addFavorite(.ehentai, "1", "tok", 0)
        try await FavoritesClient.noop.moveFavorites(.ehentai, ["1"], 1)
        try await FavoritesClient.noop.removeFavorites(.ehentai, ["1"])

        let failing = FavoritesClient.failing(.loginRequired)
        await #expect(throws: AppError.loginRequired) {
            try await failing.addFavorite(.ehentai, "1", "tok", 0)
        }
        await #expect(throws: AppError.loginRequired) {
            try await failing.moveFavorites(.ehentai, ["1"], 1)
        }
        await #expect(throws: AppError.loginRequired) {
            try await failing.removeFavorites(.ehentai, ["1"])
        }

        let recordedAdd = Mutex<String?>(nil)
        try await withDependencies {
            var custom = FavoritesClient.unimplemented
            custom.addFavorite = { _, gid, _, _ in
                recordedAdd.withLock({ $0 = gid })
            }
            $0.favoritesClient = custom
        } operation: {
            @Dependency(\.favoritesClient) var injected
            try await injected.addFavorite(.ehentai, "777", "abc", 3)
        }
        #expect(recordedAdd.withLock({ $0 }) == "777")
    }

    // MARK: FavoriteMark & Overlay

    @Test
    func sharedFavoriteMarksDefaultsEmptyAndSharesInMemoryMutations() {
        let storage = InMemoryStorage()
        withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            @Shared(.favoriteMarks) var first: [String: FavoriteMark]
            @Shared(.favoriteMarks) var second: [String: FavoriteMark]

            #expect(first.isEmpty)
            #expect(second.isEmpty)

            $first.withLock { marks in
                marks["101"] = .favorited(2)
                marks["202"] = .notFavorited
            }

            #expect(second == ["101": .favorited(2), "202": .notFavorited])
        }
    }

    @Test
    func applyingFavoriteMarksLeavesGalleryUnchangedWhenKeyAbsent() {
        let user = User(favoriteCategories: [3: "Read Later"])
        let unfavorited = makeGallery(gid: "101", favoriteTagIndex: nil, favoriteTagName: nil)
        let favorited = makeGallery(gid: "202", favoriteTagIndex: 1, favoriteTagName: "Favorites 1")

        let overlaidUnfavorited = unfavorited.applying(favoriteMarks: ["999": .favorited(3)], user: user)
        #expect(overlaidUnfavorited.favoriteTagIndex == nil)
        #expect(overlaidUnfavorited.favoriteTagName == nil)
        #expect(overlaidUnfavorited.isFavorite == false)

        let overlaidFavorited = favorited.applying(favoriteMarks: ["999": .notFavorited], user: user)
        #expect(overlaidFavorited.favoriteTagIndex == 1)
        #expect(overlaidFavorited.favoriteTagName == "Favorites 1")
        #expect(overlaidFavorited.isFavorite)
    }

    @Test
    func applyingFavoriteMarksOverlaysCustomCategoryNameOnUnfavoritedGallery() {
        let user = User(favoriteCategories: [3: "Read Later"])
        let gallery = makeGallery(gid: "101", favoriteTagIndex: nil, favoriteTagName: nil)

        let overlaid = gallery.applying(favoriteMarks: ["101": .favorited(3)], user: user)
        #expect(overlaid.favoriteTagIndex == 3)
        #expect(overlaid.favoriteTagName == "Read Later")
        #expect(overlaid.isFavorite)
    }

    @Test
    func applyingFavoriteMarksFallsBackToLocalizedDefaultName() {
        let gallery = makeGallery(gid: "101", favoriteTagIndex: nil, favoriteTagName: nil)

        let emptyUser = User()
        let overlaidDefault = gallery.applying(favoriteMarks: ["101": .favorited(6)], user: emptyUser)
        #expect(overlaidDefault.favoriteTagIndex == 6)
        #expect(overlaidDefault.favoriteTagName == emptyUser.getFavoriteCategory(index: 6))

        let siteDefaultUser = User(favoriteCategories: [6: "Favorites 6"])
        let overlaidSiteDefault = gallery.applying(favoriteMarks: ["101": .favorited(6)], user: siteDefaultUser)
        #expect(overlaidSiteDefault.favoriteTagIndex == 6)
        #expect(overlaidSiteDefault.favoriteTagName == siteDefaultUser.getFavoriteCategory(index: 6))
    }

    @Test(arguments: [-1, 10])
    func applyingFavoriteMarksIgnoresOutOfRangeSlots(_ slot: Int) {
        let user = User(favoriteCategories: [2: "Saved"])
        let gallery = makeGallery(gid: "101", favoriteTagIndex: 2, favoriteTagName: "Saved")

        let overlaid = gallery.applying(favoriteMarks: ["101": .favorited(slot)], user: user)
        #expect(overlaid.favoriteTagIndex == 2)
        #expect(overlaid.favoriteTagName == "Saved")
        #expect(overlaid.isFavorite)
    }

    @Test
    func applyingFavoriteMarksClearsStaleFavoriteOnNotFavorited() {
        let user = User()
        let gallery = makeGallery(gid: "101", favoriteTagIndex: 2, favoriteTagName: "Favorites 2")

        let overlaid = gallery.applying(favoriteMarks: ["101": .notFavorited], user: user)
        #expect(overlaid.favoriteTagIndex == nil)
        #expect(overlaid.favoriteTagName == nil)
        #expect(overlaid.isFavorite == false)
    }

    private func makeGallery(
        gid: String,
        favoriteTagIndex: Int?,
        favoriteTagName: String?
    ) -> Gallery {
        Gallery(
            gid: gid,
            token: "abc123",
            title: "Fixture Gallery \(gid)",
            rating: 4.5,
            tags: [],
            category: .doujinshi,
            uploader: "Uploader",
            pageCount: 24,
            postedDate: .now,
            coverURL: nil,
            galleryURL: nil,
            favoriteTagIndex: favoriteTagIndex,
            favoriteTagName: favoriteTagName
        )
    }
}

// MARK: Token-Isolated URLProtocol Stub

private enum StubOutcome: Sendable {
    case http(status: Int, data: Data)
    case transportFailure(URLError.Code)
}

private struct StubSessionHandle: Sendable {
    let session: URLSession
    private let token: UUID

    init(session: URLSession, token: UUID) {
        self.session = session
        self.token = token
    }

    var receivedRequests: [URLRequest] {
        FavoritesStubProtocol.receivedRequests(for: token)
    }

    func tearDown() {
        session.invalidateAndCancel()
        FavoritesStubProtocol.remove(token: token)
    }
}

private func makeStubbedSession(responses: [StubOutcome]) -> StubSessionHandle {
    let token = UUID()
    FavoritesStubProtocol.register(responses: responses, for: token)

    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [FavoritesStubProtocol.self]
    configuration.httpAdditionalHeaders = [FavoritesStubProtocol.tokenHeader: token.uuidString]
    return StubSessionHandle(session: URLSession(configuration: configuration), token: token)
}

private final class FavoritesStubState: Sendable {
    struct Storage: Sendable {
        var remainingResponses: [StubOutcome]
        var receivedRequests: [URLRequest] = []
    }

    private let storage: Mutex<Storage>

    init(responses: [StubOutcome]) {
        self.storage = Mutex(Storage(remainingResponses: responses))
    }

    var receivedRequests: [URLRequest] {
        storage.withLock({ $0.receivedRequests })
    }

    func recordAndTakeOutcome(for request: URLRequest) -> StubOutcome? {
        storage.withLock { storage in
            storage.receivedRequests.append(request)
            guard !storage.remainingResponses.isEmpty else { return nil }
            return storage.remainingResponses.removeFirst()
        }
    }
}

private final class FavoritesStubProtocol: URLProtocol {
    static let tokenHeader = "X-EhPanda-FavoritesClient-Stub-Token"

    private static let registry = Mutex<[UUID: FavoritesStubState]>([:])

    static func register(responses: [StubOutcome], for token: UUID) {
        registry.withLock({ $0[token] = FavoritesStubState(responses: responses) })
    }

    static func remove(token: UUID) {
        registry.withLock({ $0[token] = nil })
    }

    static func receivedRequests(for token: UUID) -> [URLRequest] {
        registry.withLock({ $0[token] })?.receivedRequests ?? []
    }

    override static func canInit(with request: URLRequest) -> Bool { true }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard
            let tokenValue = request.value(forHTTPHeaderField: Self.tokenHeader),
            let token = UUID(uuidString: tokenValue),
            let state = Self.registry.withLock({ $0[token] })
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        var recordedRequest = request
        recordedRequest.setValue(nil, forHTTPHeaderField: Self.tokenHeader)
        if let body = Self.requestBody(from: request) {
            recordedRequest.httpBodyStream = nil
            recordedRequest.httpBody = body
        }

        guard let outcome = state.recordAndTakeOutcome(for: recordedRequest) else {
            client?.urlProtocol(self, didFailWithError: URLError(.resourceUnavailable))
            return
        }

        switch outcome {
        case .transportFailure(let code):
            client?.urlProtocol(self, didFailWithError: URLError(code))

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
        }
    }

    override func stopLoading() {}

    private static func requestBody(from request: URLRequest) -> Data? {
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
