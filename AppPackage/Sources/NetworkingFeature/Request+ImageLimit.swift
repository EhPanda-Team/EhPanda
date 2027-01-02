public import AppModels
import AppTools
public import Foundation
import Kanna
public import ParserFeature

public struct ImageLimitsHomeRequest: Request {
    public init(
        host: GalleryHost,
        urlSession: URLSession = .shared,
        allowsCellular: Bool = true
    ) {
        self.host = host
        self.urlSession = urlSession
        self.allowsCellular = allowsCellular
    }
    public let host: GalleryHost
    public var urlSession: URLSession = .shared
    public var allowsCellular = true

    public func response() async throws(AppError) -> ImageLimitHomeSnapshot {
        let request = urlRequest(
            url: Defaults.URL.home(host: host),
            allowsCellular: allowsCellular
        )
        let (data, response) = try await fetch(request, in: urlSession)
        try requireSuccessStatus(response)
        do {
            let document = try htmlDocument(data: data)
            return try parseResponse(doc: document, Parser.parseImageLimitsHome)
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct ExchangeBalancesRequest: Request {
    public init(
        host: GalleryHost,
        urlSession: URLSession = .shared,
        allowsCellular: Bool = true
    ) {
        self.host = host
        self.urlSession = urlSession
        self.allowsCellular = allowsCellular
    }
    public let host: GalleryHost
    public var urlSession: URLSession = .shared
    public var allowsCellular = true

    public func response() async throws(AppError) -> ImageLimitBalances {
        let request = urlRequest(
            url: Defaults.URL.exchangeGP(host: host),
            allowsCellular: allowsCellular
        )
        let (data, response) = try await fetch(request, in: urlSession)
        try requireSuccessStatus(response)
        do {
            let document = try htmlDocument(data: data)
            return try parseResponse(doc: document, Parser.parseExchangeBalances)
        } catch {
            throw mapAppError(error: error)
        }
    }
}

public struct ImageLimitPurchaseRequest: Sendable {
    public init(
        host: GalleryHost,
        offer: ImageLimitPurchaseOffer,
        urlSession: URLSession = .shared,
        allowsCellular: Bool = true
    ) {
        self.host = host
        self.offer = offer
        self.urlSession = urlSession
        self.allowsCellular = allowsCellular
    }
    public let host: GalleryHost
    public let offer: ImageLimitPurchaseOffer
    public let urlSession: URLSession
    public let allowsCellular: Bool

    public func response() async throws(ImageLimitPurchaseError) -> ImageLimitHomeSnapshot {
        let transport = PurchaseTransport()
        var request = transport.urlRequest(
            url: Defaults.URL.home(host: host),
            allowsCellular: allowsCellular
        )
        request.httpMethod = "POST"
        let body = [URLQueryItem(name: offer.formFieldName, value: offer.formFieldValue)]
            .formURLEncodedString()
        request.httpBody = Data(body.utf8)
        request.setURLEncodedContentType()

        let data: Data
        let response: URLResponse
        do throws(AppError) {
            // Single attempt only: retrying a GP-spending POST can double-charge the account.
            (data, response) = try await transport.fetch(request, in: urlSession, attempts: 1)
            try transport.requireSuccessStatus(response)
        } catch {
            throw .appError(error)
        }

        let document: any HTMLDocument
        do {
            document = try transport.htmlDocument(data: data)
        } catch {
            throw .appError(transport.mapAppError(error: error))
        }

        return try Parser.parseImageLimitPurchaseResponse(doc: document)
    }
}

private struct PurchaseTransport: Request {
    func response() async throws(AppError) {}
}
