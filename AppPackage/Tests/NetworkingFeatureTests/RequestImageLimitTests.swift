import AppModels
import AppTools
import Foundation
@testable import NetworkingFeature
import ParserFeature
import Testing
import TestingSupport

@Suite
struct RequestImageLimitTests {
    @Test
    func homeRequestParsesValidHTMLAndRejectsErrors() async throws {
        let url = Defaults.URL.home(host: .ehentai)
        let validData = try fixtureData(.imageLimitsAccountNormal)
        let (validSession, validHandle) = makeStubbedSession(
            script: StubScript([url: [.http(status: 200, data: validData)]])
        )
        defer { cleanUp(session: validSession, handle: validHandle) }

        let snapshot = try await capture { () async throws(AppError) -> ImageLimitHomeSnapshot in
            try await ImageLimitsHomeRequest(host: .ehentai, urlSession: validSession).response()
        }
        .get()
        let request = try #require(validHandle.receivedRequests.first)
        #expect(request.httpMethod == "GET")
        expectEquivalentURL(request.url, url)
        #expect(
            snapshot.mode == .accountBased(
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

        let wrongPageData = try fixtureData(.frontPageExtendedList)
        let (wrongSession, wrongHandle) = makeStubbedSession(
            script: StubScript([url: [.http(status: 200, data: wrongPageData)]])
        )
        defer { cleanUp(session: wrongSession, handle: wrongHandle) }

        let wrongResult = await capture { () async throws(AppError) -> ImageLimitHomeSnapshot in
            try await ImageLimitsHomeRequest(host: .ehentai, urlSession: wrongSession).response()
        }
        #expect(wrongResult == .failure(.parseFailed))

        let (errorSession, errorHandle) = makeStubbedSession(
            script: StubScript([url: Array(repeating: .http(status: 500, data: Data()), count: 4)])
        )
        defer { cleanUp(session: errorSession, handle: errorHandle) }

        let httpErrorResult = await capture { () async throws(AppError) -> ImageLimitHomeSnapshot in
            try await ImageLimitsHomeRequest(host: .ehentai, urlSession: errorSession).response()
        }
        #expect(httpErrorResult == .failure(.networkingFailed))
    }

    @Test
    func exchangeRequestParsesValidHTMLAndRejectsErrors() async throws {
        let url = Defaults.URL.exchangeGP(host: .ehentai)
        let validData = try fixtureData(.exchangeGP)
        let (validSession, validHandle) = makeStubbedSession(
            script: StubScript([url: [.http(status: 200, data: validData)]])
        )
        defer { cleanUp(session: validSession, handle: validHandle) }

        let balances = try await capture { () async throws(AppError) -> ImageLimitBalances in
            try await ExchangeBalancesRequest(host: .ehentai, urlSession: validSession).response()
        }
        .get()
        #expect(
            balances == ImageLimitBalances(
                galleryPoints: 125_500,
                credits: 42_000,
                creditsPerThousandGP: 200
            )
        )

        let wrongPageData = try fixtureData(.galleryDetail)
        let (wrongSession, wrongHandle) = makeStubbedSession(
            script: StubScript([url: [.http(status: 200, data: wrongPageData)]])
        )
        defer { cleanUp(session: wrongSession, handle: wrongHandle) }

        let wrongResult = await capture { () async throws(AppError) -> ImageLimitBalances in
            try await ExchangeBalancesRequest(host: .ehentai, urlSession: wrongSession).response()
        }
        #expect(wrongResult == .failure(.parseFailed))

        let (errorSession, errorHandle) = makeStubbedSession(
            script: StubScript([url: Array(repeating: .http(status: 500, data: Data()), count: 4)])
        )
        defer { cleanUp(session: errorSession, handle: errorHandle) }

        let errorResult = await capture { () async throws(AppError) -> ImageLimitBalances in
            try await ExchangeBalancesRequest(host: .ehentai, urlSession: errorSession).response()
        }
        #expect(errorResult == .failure(.networkingFailed))
    }

    @Test
    func purchaseRequestPostsFormAndExecutesSingleAttemptSuccess() async throws {
        let url = Defaults.URL.home(host: .ehentai)
        let offer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 1_240,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )
        let postResetData = try fixtureData(.imageLimitsAccountDisabled)
        let (session, handle) = makeStubbedSession(
            script: StubScript([url: [.http(status: 200, data: postResetData)]])
        )
        defer { cleanUp(session: session, handle: handle) }

        let snapshot = try await capturePurchase {
            () async throws(ImageLimitPurchaseError) -> ImageLimitHomeSnapshot in
            try await ImageLimitPurchaseRequest(
                host: .ehentai,
                offer: offer,
                urlSession: session
            )
            .response()
        }
        .get()

        #expect(handle.attempts(for: url) == 1)
        let request = try #require(handle.receivedRequests.first)
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/x-www-form-urlencoded")
        let body = request.httpBody.flatMap({ String(data: $0, encoding: .utf8) })
        #expect(body == "reset_imagelimit=Reset%20Quota")
        #expect(
            snapshot.mode == .accountBased(
                used: 0,
                limit: 5_000,
                resetOffer: ImageLimitPurchaseOffer(
                    kind: .resetLimit,
                    costGP: 0,
                    formFieldName: "reset_imagelimit",
                    formFieldValue: "Reset Quota",
                    isDisabledBySite: true
                )
            )
        )
    }

    @Test(arguments: [
        StubStep.http(status: 500, data: Data()),
        StubStep.http(status: 503, data: Data()),
        StubStep.transportFailure(.timedOut)
    ])
    func purchaseRequestNeverRetriesOnTransientFailures(step: StubStep) async throws {
        let url = Defaults.URL.home(host: .ehentai)
        let offer = ImageLimitPurchaseOffer(
            kind: .unlock24Hours,
            costGP: 2_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "24-Hour Unlock"
        )
        let (session, handle) = makeStubbedSession(
            script: StubScript([url: [step, step, step, step]])
        )
        defer { cleanUp(session: session, handle: handle) }

        let result = await capturePurchase {
            () async throws(ImageLimitPurchaseError) -> ImageLimitHomeSnapshot in
            try await ImageLimitPurchaseRequest(
                host: .ehentai,
                offer: offer,
                urlSession: session
            )
            .response()
        }

        #expect(handle.attempts(for: url) == 1)
        #expect(result == .failure(.appError(.networkingFailed)))
    }

    @Test
    func purchaseRequestSurfacesSiteRefusalAndRejectsWrongPage2xx() async throws {
        let url = Defaults.URL.home(host: .ehentai)
        let offer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 5_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )

        let refusalData = try fixtureData(.imageLimitsPurchaseRefused)
        let (refusalSession, refusalHandle) = makeStubbedSession(
            script: StubScript([url: [.http(status: 200, data: refusalData)]])
        )
        defer { cleanUp(session: refusalSession, handle: refusalHandle) }

        let refusalResult = await capturePurchase {
            () async throws(ImageLimitPurchaseError) -> ImageLimitHomeSnapshot in
            try await ImageLimitPurchaseRequest(
                host: .ehentai,
                offer: offer,
                urlSession: refusalSession
            )
            .response()
        }
        #expect(refusalHandle.attempts(for: url) == 1)
        #expect(
            refusalResult
                == .failure(.siteRefused("Insufficient GP and Credits to complete this quota reset."))
        )

        let wrongPageData = try fixtureData(.frontPageExtendedList)
        let (wrongSession, wrongHandle) = makeStubbedSession(
            script: StubScript([url: [.http(status: 200, data: wrongPageData)]])
        )
        defer { cleanUp(session: wrongSession, handle: wrongHandle) }

        let wrongResult = await capturePurchase {
            () async throws(ImageLimitPurchaseError) -> ImageLimitHomeSnapshot in
            try await ImageLimitPurchaseRequest(
                host: .ehentai,
                offer: offer,
                urlSession: wrongSession
            )
            .response()
        }
        #expect(wrongHandle.attempts(for: url) == 1)
        #expect(wrongResult == .failure(.appError(.parseFailed)))
    }
}

private func capturePurchase<T: Sendable>(
    _ operation: () async throws(ImageLimitPurchaseError) -> T
) async -> Result<T, ImageLimitPurchaseError> {
    do throws(ImageLimitPurchaseError) {
        return .success(try await operation())
    } catch {
        return .failure(error)
    }
}

private func fixtureData(_ filename: HTMLFilename) throws -> Data {
    let url = try #require(TestFixtures.url(forResource: filename.rawValue, withExtension: "html"))
    return try Data(contentsOf: url)
}

private func cleanUp(session: URLSession, handle: StubHandle) {
    session.invalidateAndCancel()
    handle.tearDown()
}
