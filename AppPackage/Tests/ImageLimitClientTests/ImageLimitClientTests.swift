import AppModels
import AppTools
import ComposableArchitecture
import Foundation
import ImageLimitClient
import Synchronization
import Testing
import TestingSupport

struct ImageLimitClientTests {
    @Test
    func liveFetchStatusCombinesHomeAndExchangeEndpoints() async throws {
        let homeURL = Defaults.URL.home(host: .ehentai)
        let exchangeURL = Defaults.URL.exchangeGP(host: .ehentai)
        let homeData = try fixtureData(.imageLimitsAccountNormal)
        let exchangeData = try fixtureData(.exchangeGP)
        let stub = makeStubbedSession(handlers: [
            key(for: homeURL): [.http(status: 200, data: homeData)],
            key(for: exchangeURL): [.http(status: 200, data: exchangeData)]
        ])
        defer { stub.tearDown() }

        let client = ImageLimitClient.live(urlSession: stub.session)
        let status = try await client.fetchStatus(.ehentai)

        #expect(
            status.mode == .accountBased(
                used: 1_240,
                limit: 5_000,
                resetOffer: ImageLimitPurchaseOffer(
                    kind: .resetLimit,
                    costGP: 1_240,
                    formFieldName: "reset_imagelimit",
                    formFieldValue: "Reset Quota"
                )
            )
        )
        #expect(
            status.balances == ImageLimitBalances(
                galleryPoints: 125_500,
                credits: 42_000,
                creditsPerThousandGP: 200
            )
        )
        #expect(stub.receivedRequests.count == 2)
    }

    @Test
    func liveFetchPurchaseQuoteReturnsFreshOfferAndRejectsMissingOffer() async throws {
        let homeURL = Defaults.URL.home(host: .ehentai)
        let exchangeURL = Defaults.URL.exchangeGP(host: .ehentai)
        let restrictedData = try fixtureData(.imageLimitsIPRestricted)
        let exchangeData = try fixtureData(.exchangeGP)
        let stub = makeStubbedSession(handlers: [
            key(for: homeURL): [.http(status: 200, data: restrictedData)],
            key(for: exchangeURL): [.http(status: 200, data: exchangeData)]
        ])
        defer { stub.tearDown() }

        let client = ImageLimitClient.live(urlSession: stub.session)
        let quote = try await client.fetchPurchaseQuote(.ehentai, .unlock24Hours)

        #expect(quote.offer.kind == .unlock24Hours)
        #expect(quote.offer.costGP == 2_000)

        let unlimitedData = try fixtureData(.imageLimitsUnlimited)
        let unavailableStub = makeStubbedSession(handlers: [
            key(for: homeURL): [.http(status: 200, data: unlimitedData)],
            key(for: exchangeURL): [.http(status: 200, data: exchangeData)]
        ])
        defer { unavailableStub.tearDown() }

        let failingClient = ImageLimitClient.live(urlSession: unavailableStub.session)
        await #expect(throws: AppError.parseFailed) {
            try await failingClient.fetchPurchaseQuote(.ehentai, .resetLimit)
        }
    }

    @Test
    func livePurchaseExecutesSingleAttemptAndRefreshesBalances() async throws {
        let homeURL = Defaults.URL.home(host: .ehentai)
        let exchangeURL = Defaults.URL.exchangeGP(host: .ehentai)
        let postResetHome = try fixtureData(.imageLimitsAccountDisabled)
        let updatedExchange = Data(
            """
            <html><body><div class="outer">
              <div><h2>Buy GP</h2><div>Available: 42,000 Credits</div></div>
              <div><h2>Sell GP</h2><div>Available: 120.500 kGP</div></div>
            </div></body></html>
            """.utf8
        )
        let stub = makeStubbedSession(handlers: [
            key(for: homeURL): [.http(status: 200, data: postResetHome)],
            key(for: exchangeURL): [.http(status: 200, data: updatedExchange)]
        ])
        defer { stub.tearDown() }

        let offer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 5_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )
        let quote = ImageLimitPurchaseQuote(
            status: ImageLimitStatus(
                mode: .accountBased(used: 5_000, limit: 5_000, resetOffer: offer),
                balances: ImageLimitBalances(galleryPoints: 125_500, credits: 42_000, creditsPerThousandGP: 200)
            ),
            offer: offer
        )

        let client = ImageLimitClient.live(urlSession: stub.session)
        let updatedStatus = try await client.purchaseResetOrUnlock(.ehentai, quote)

        #expect(updatedStatus.balances.galleryPoints == 120_500)
        #expect(updatedStatus.balances.credits == 42_000)
        let postRequests = stub.receivedRequests.filter({ $0.httpMethod == "POST" })
        #expect(postRequests.count == 1)
    }

    @Test
    func livePurchasePropagatesSiteRefusalAndNeverRetriesPost() async throws {
        let homeURL = Defaults.URL.home(host: .ehentai)
        let refusalData = try fixtureData(.imageLimitsPurchaseRefused)
        let refusalStub = makeStubbedSession(handlers: [
            key(for: homeURL): [.http(status: 200, data: refusalData)]
        ])
        defer { refusalStub.tearDown() }

        let offer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 5_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )
        let quote = ImageLimitPurchaseQuote(
            status: ImageLimitStatus(
                mode: .accountBased(used: 5_000, limit: 5_000, resetOffer: offer),
                balances: ImageLimitBalances(galleryPoints: 100, credits: 0, creditsPerThousandGP: 200)
            ),
            offer: offer
        )

        let refusalClient = ImageLimitClient.live(urlSession: refusalStub.session)
        let refusalError = await #expect(throws: ImageLimitPurchaseError.self) {
            try await refusalClient.purchaseResetOrUnlock(.ehentai, quote)
        }
        #expect(refusalError == .siteRefused("Insufficient GP and Credits to complete this quota reset."))
        #expect(refusalStub.receivedRequests.count == 1)

        let failureStub = makeStubbedSession(handlers: [
            key(for: homeURL): [
                .http(status: 500, data: Data()),
                .http(status: 200, data: try fixtureData(.imageLimitsAccountDisabled))
            ]
        ])
        defer { failureStub.tearDown() }
        let failureClient = ImageLimitClient.live(urlSession: failureStub.session)
        let serverError = await #expect(throws: ImageLimitPurchaseError.self) {
            try await failureClient.purchaseResetOrUnlock(.ehentai, quote)
        }
        #expect(serverError == .appError(.networkingFailed))
        #expect(failureStub.receivedRequests.count == 1)
    }
}

private func fixtureData(_ filename: HTMLFilename) throws -> Data {
    let url = try #require(TestFixtures.url(forResource: filename.rawValue, withExtension: "html"))
    return try Data(contentsOf: url)
}

private func key(for url: URL) -> String {
    url.absoluteString
}

private enum StubStep: Sendable {
    case http(status: Int, data: Data)
}

private final class StubHandle: Sendable {
    let session: URLSession
    private let token: UUID

    init(session: URLSession, token: UUID) {
        self.session = session
        self.token = token
    }

    var receivedRequests: [URLRequest] {
        ClientStubURLProtocol.receivedRequests(for: token)
    }

    func tearDown() {
        session.invalidateAndCancel()
        ClientStubURLProtocol.remove(token: token)
    }
}

private func makeStubbedSession(handlers: [String: [StubStep]]) -> StubHandle {
    let token = UUID()
    ClientStubURLProtocol.register(handlers: handlers, for: token)
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [ClientStubURLProtocol.self]
    configuration.httpAdditionalHeaders = [ClientStubURLProtocol.tokenHeader: token.uuidString]
    return StubHandle(session: URLSession(configuration: configuration), token: token)
}

private struct ClientStubStorage: Sendable {
    var queues: [String: [StubStep]]
    var requests = [URLRequest]()
}

private final class ClientStubState: Sendable {
    private let storage: Mutex<ClientStubStorage>

    init(queues: [String: [StubStep]]) {
        self.storage = Mutex(ClientStubStorage(queues: queues))
    }

    func nextStep(for request: URLRequest) -> StubStep? {
        storage.withLock { state in
            state.requests.append(request)
            guard let key = request.url?.absoluteString,
                  var queue = state.queues[key],
                  !queue.isEmpty
            else {
                return nil
            }
            let step = queue.removeFirst()
            state.queues[key] = queue
            return step
        }
    }

    var requests: [URLRequest] {
        storage.withLock(\.requests)
    }
}

private final class ClientStubURLProtocol: URLProtocol {
    static let tokenHeader = "X-ImageLimitClient-Stub"

    private static let states = Mutex<[UUID: ClientStubState]>([:])

    static func register(handlers: [String: [StubStep]], for token: UUID) {
        states.withLock({ $0[token] = ClientStubState(queues: handlers) })
    }

    static func remove(token: UUID) {
        states.withLock({ $0[token] = nil })
    }

    static func receivedRequests(for token: UUID) -> [URLRequest] {
        states.withLock({ $0[token]?.requests ?? [] })
    }

    override static func canInit(with request: URLRequest) -> Bool {
        true
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let tokenValue = request.value(forHTTPHeaderField: Self.tokenHeader),
              let token = UUID(uuidString: tokenValue),
              let state = Self.states.withLock({ $0[token] }),
              let step = state.nextStep(for: request),
              let url = request.url
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        switch step {
        case .http(let status, let data):
            guard let response = HTTPURLResponse(
                url: url,
                statusCode: status,
                httpVersion: nil,
                headerFields: ["Content-Type": "text/html"]
            ) else {
                client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
                return
            }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        }
    }

    override func stopLoading() {}
}
