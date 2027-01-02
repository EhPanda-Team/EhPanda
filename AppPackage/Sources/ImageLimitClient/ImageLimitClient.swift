public import AppModels
public import ComposableArchitecture
public import Foundation
import NetworkingFeature
import ParserFeature

public struct ImageLimitClient: Sendable {
    public var fetchStatus: @Sendable (
        _ host: GalleryHost
    ) async throws(AppError) -> ImageLimitStatus

    public var fetchPurchaseQuote: @Sendable (
        _ host: GalleryHost,
        _ kind: ImageLimitPurchaseOffer.Kind
    ) async throws(AppError) -> ImageLimitPurchaseQuote

    public var purchaseResetOrUnlock: @Sendable (
        _ host: GalleryHost,
        _ quote: ImageLimitPurchaseQuote
    ) async throws(ImageLimitPurchaseError) -> ImageLimitStatus

    public init(
        fetchStatus: @escaping @Sendable (_ host: GalleryHost) async throws(AppError) -> ImageLimitStatus,
        fetchPurchaseQuote: @escaping @Sendable (
            _ host: GalleryHost,
            _ kind: ImageLimitPurchaseOffer.Kind
        ) async throws(AppError) -> ImageLimitPurchaseQuote,
        purchaseResetOrUnlock: @escaping @Sendable (
            _ host: GalleryHost,
            _ quote: ImageLimitPurchaseQuote
        ) async throws(ImageLimitPurchaseError) -> ImageLimitStatus
    ) {
        self.fetchStatus = fetchStatus
        self.fetchPurchaseQuote = fetchPurchaseQuote
        self.purchaseResetOrUnlock = purchaseResetOrUnlock
    }
}

// MARK: Live
extension ImageLimitClient {
    public static let live = live(urlSession: .shared)

    public static func live(urlSession: URLSession) -> Self {
        Self(
            fetchStatus: { (host) async throws(AppError) in
                try await fetchLiveStatus(host: host, urlSession: urlSession)
            },
            fetchPurchaseQuote: { (host, kind) async throws(AppError) in
                let status = try await fetchLiveStatus(host: host, urlSession: urlSession)
                guard let offer = status.mode.purchaseOffer, offer.kind == kind else {
                    throw .parseFailed
                }
                return ImageLimitPurchaseQuote(status: status, offer: offer)
            },
            purchaseResetOrUnlock: { (host, quote) async throws(ImageLimitPurchaseError) in
                let homeSnapshot = try await ImageLimitPurchaseRequest(
                    host: host,
                    offer: quote.offer,
                    urlSession: urlSession
                )
                .response()

                // The POST already succeeded on the server; if the follow-up balance read fails,
                // keep the confirmed quota reset instead of surfacing a failed purchase that might
                // invite a duplicate spend.
                let updatedBalances: ImageLimitBalances
                do throws(AppError) {
                    updatedBalances = try await ExchangeBalancesRequest(
                        host: host,
                        urlSession: urlSession
                    )
                    .response()
                } catch {
                    updatedBalances = quote.status.balances
                }
                return ImageLimitStatus(mode: homeSnapshot.mode, balances: updatedBalances)
            }
        )
    }

    private static func fetchLiveStatus(
        host: GalleryHost,
        urlSession: URLSession
    ) async throws(AppError) -> ImageLimitStatus {
        do {
            async let homeSnapshot = ImageLimitsHomeRequest(
                host: host,
                urlSession: urlSession
            )
            .response()
            async let balances = ExchangeBalancesRequest(
                host: host,
                urlSession: urlSession
            )
            .response()
            let (resolvedHome, resolvedBalances) = try await (homeSnapshot, balances)
            return ImageLimitStatus(mode: resolvedHome.mode, balances: resolvedBalances)
        } catch let appError as AppError {
            throw appError
        } catch {
            throw .unknown
        }
    }
}

// MARK: API
public enum ImageLimitClientKey: DependencyKey {
    public static let liveValue = ImageLimitClient.live
    public static let previewValue = ImageLimitClient.noop
    public static let testValue = ImageLimitClient.unimplemented
}

extension DependencyValues {
    public var imageLimitClient: ImageLimitClient {
        get { self[ImageLimitClientKey.self] }
        set { self[ImageLimitClientKey.self] = newValue }
    }
}

// MARK: Test
extension ImageLimitClient {
    public static let noop = Self(
        fetchStatus: { (_: GalleryHost) async throws(AppError) in
            ImageLimitStatus(
                mode: .unlimited,
                balances: ImageLimitBalances(galleryPoints: 0, credits: 0)
            )
        },
        fetchPurchaseQuote: { (_: GalleryHost, kind: ImageLimitPurchaseOffer.Kind) async throws(AppError) in
            let offer = ImageLimitPurchaseOffer(
                kind: kind,
                costGP: 0,
                formFieldName: "reset_imagelimit",
                formFieldValue: "Reset Quota",
                isDisabledBySite: true
            )
            return ImageLimitPurchaseQuote(
                status: ImageLimitStatus(
                    mode: .unlimited,
                    balances: ImageLimitBalances(galleryPoints: 0, credits: 0)
                ),
                offer: offer
            )
        },
        purchaseResetOrUnlock: { (_, quote) async throws(ImageLimitPurchaseError) in
            quote.status
        }
    )

    public static let unimplemented = Self(
        fetchStatus: IssueReporting.unimplemented(
            "ImageLimitClient.fetchStatus",
            throwing: AppError.unknown
        ),
        fetchPurchaseQuote: IssueReporting.unimplemented(
            "ImageLimitClient.fetchPurchaseQuote",
            throwing: AppError.unknown
        ),
        purchaseResetOrUnlock: IssueReporting.unimplemented(
            "ImageLimitClient.purchaseResetOrUnlock",
            throwing: ImageLimitPurchaseError.appError(.unknown)
        )
    )

    public static func failing(
        statusError: AppError = .networkingFailed,
        purchaseError: ImageLimitPurchaseError = .appError(.networkingFailed)
    ) -> Self {
        Self(
            fetchStatus: { (_: GalleryHost) async throws(AppError) in
                throw statusError
            },
            fetchPurchaseQuote: { (_: GalleryHost, _: ImageLimitPurchaseOffer.Kind) async throws(AppError) in
                throw statusError
            },
            purchaseResetOrUnlock: { (_, _) async throws(ImageLimitPurchaseError) in
                throw purchaseError
            }
        )
    }
}
