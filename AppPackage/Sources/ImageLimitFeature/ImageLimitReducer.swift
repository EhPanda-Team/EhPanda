public import AppComponents
public import AppModels
import AppTools
public import ComposableArchitecture
public import Foundation
import ImageLimitClient
import Resources

@Reducer
public struct ImageLimitReducer: Sendable {
    public enum Dialog: Equatable, Sendable {
        case confirmPurchase(ImageLimitPurchaseQuote)
    }

    public enum Delegate: Equatable, Sendable {
        case statusLoaded(ImageLimitStatus)
        case purchaseSucceeded(ImageLimitPurchaseOffer.Kind, ImageLimitStatus)
        case purchaseFailed(title: LocalizedStringResource, message: LocalizedStringResource)
    }

    public enum LoadState: Equatable, Sendable {
        case idle
        case loading
        case loaded(ImageLimitStatus)
        case failed(AppError)
    }

    private enum CancelID {
        case fetchStatus
        case fetchQuote
        case purchase
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        public var loadState: LoadState
        public var isRefreshing: Bool
        public var isPreparingPurchase: Bool
        public var isPurchasing: Bool
        public var activeHost: GalleryHost
        @Presents public var confirmationDialog: ConfirmationDialogState<Dialog>?

        public var loadedStatus: ImageLimitStatus? {
            switch loadState {
            case .loaded(let status):
                status
            case .idle, .loading, .failed:
                nil
            }
        }

        public var isConfirmationPresented: Bool {
            confirmationDialog != nil
        }

        public init(
            loadState: LoadState = .idle,
            isRefreshing: Bool = false,
            isPreparingPurchase: Bool = false,
            isPurchasing: Bool = false,
            activeHost: GalleryHost = .ehentai,
            confirmationDialog: ConfirmationDialogState<Dialog>? = nil
        ) {
            self.loadState = loadState
            self.isRefreshing = isRefreshing
            self.isPreparingPurchase = isPreparingPurchase
            self.isPurchasing = isPurchasing
            self.activeHost = activeHost
            self.confirmationDialog = confirmationDialog
        }
    }

    public enum Action: Equatable {
        case refresh(host: GalleryHost)
        case refreshIfIdle(host: GalleryHost)
        case fetchStatusDone(Result<ImageLimitStatus, AppError>)
        case purchaseButtonTapped
        case fetchPurchaseQuoteDone(Result<ImageLimitPurchaseQuote, AppError>)
        case confirmationDialog(PresentationAction<Dialog>)
        case purchaseDone(
            kind: ImageLimitPurchaseOffer.Kind,
            Result<ImageLimitStatus, ImageLimitPurchaseError>
        )
        case resetForSignedOut
        case delegate(Delegate)
    }

    @Dependency(\.imageLimitClient) private var imageLimitClient

    public init() {}

    public var body: some Reducer<State, Action> {
        Reduce { state, action in
            switch action {
            case .refresh(let host):
                state.activeHost = host
                switch state.loadState {
                case .idle, .failed:
                    state.loadState = .loading
                    state.isRefreshing = false
                case .loading:
                    state.isRefreshing = false
                case .loaded:
                    state.isRefreshing = true
                }
                return .run { send in
                    await send(
                        .fetchStatusDone(
                            await captureStatus({
                                try await imageLimitClient.fetchStatus(host)
                            })
                        )
                    )
                }
                .cancellable(id: CancelID.fetchStatus, cancelInFlight: true)

            case .refreshIfIdle(let host):
                guard case .idle = state.loadState else {
                    return .none
                }
                return .send(.refresh(host: host))

            case .fetchStatusDone(let result):
                state.isRefreshing = false
                switch result {
                case .success(let status):
                    state.loadState = .loaded(status)
                    return .send(.delegate(.statusLoaded(status)))
                case .failure(let error):
                    if case .loaded = state.loadState {
                        return .none
                    }
                    state.loadState = .failed(error)
                    return .none
                }

            case .purchaseButtonTapped:
                guard !state.isPreparingPurchase,
                      !state.isPurchasing,
                      let status = state.loadedStatus,
                      status.isPurchaseAffordable,
                      let offer = status.mode.purchaseOffer
                else {
                    return .none
                }
                state.isPreparingPurchase = true
                let host = state.activeHost
                return .run { send in
                    await send(
                        .fetchPurchaseQuoteDone(
                            await captureQuote({
                                try await imageLimitClient.fetchPurchaseQuote(host, offer.kind)
                            })
                        )
                    )
                }
                .cancellable(id: CancelID.fetchQuote, cancelInFlight: true)

            case .fetchPurchaseQuoteDone(let result):
                state.isPreparingPurchase = false
                switch result {
                case .success(let quote):
                    state.loadState = .loaded(quote.status)
                    guard quote.status.isPurchaseAffordable else {
                        state.confirmationDialog = nil
                        return .none
                    }
                    state.confirmationDialog = Self.makeConfirmationDialog(for: quote)
                    return .none
                case .failure:
                    return .send(
                        .delegate(
                            .purchaseFailed(
                                title: .imageLimitPurchaseFailedTitle,
                                message: .imageLimitPurchaseFailed
                            )
                        )
                    )
                }

            case .confirmationDialog(.presented(.confirmPurchase(let quote))):
                guard !state.isPurchasing else { return .none }
                state.isPurchasing = true
                let host = state.activeHost
                let kind = quote.offer.kind
                return .run { send in
                    await send(
                        .purchaseDone(
                            kind: kind,
                            await capturePurchase({
                                try await imageLimitClient.purchaseResetOrUnlock(host, quote)
                            })
                        )
                    )
                }
                .cancellable(id: CancelID.purchase, cancelInFlight: true)

            case .confirmationDialog:
                return .none

            case .purchaseDone(let kind, let result):
                state.isPurchasing = false
                switch result {
                case .success(let updatedStatus):
                    state.loadState = .loaded(updatedStatus)
                    return .send(.delegate(.purchaseSucceeded(kind, updatedStatus)))
                case .failure(let error):
                    let message: LocalizedStringResource = switch error {
                    case .siteRefused(let reason):
                        .imageLimitPurchaseFailedWithReason(reason)
                    case .appError:
                        .imageLimitPurchaseFailed
                    }
                    return .send(
                        .delegate(
                            .purchaseFailed(
                                title: .imageLimitPurchaseFailedTitle,
                                message: message
                            )
                        )
                    )
                }

            case .resetForSignedOut:
                state.loadState = .idle
                state.isRefreshing = false
                state.isPreparingPurchase = false
                state.isPurchasing = false
                state.confirmationDialog = nil
                return .merge(
                    .cancel(id: CancelID.fetchStatus),
                    .cancel(id: CancelID.fetchQuote),
                    .cancel(id: CancelID.purchase)
                )

            case .delegate:
                return .none
            }
        }
        .ifLet(\.$confirmationDialog, action: \.confirmationDialog)
    }

    private static func makeConfirmationDialog(
        for quote: ImageLimitPurchaseQuote
    ) -> ConfirmationDialogState<Dialog> {
        let title: LocalizedStringResource
        let message: LocalizedStringResource
        let actionTitle: LocalizedStringResource
        switch quote.offer.kind {
        case .resetLimit:
            title = .imageLimitResetConfirmTitle
            message = .imageLimitResetConfirmMessage(cost: quote.offer.costGP)
            actionTitle = .imageLimitResetConfirmAction
        case .unlock24Hours:
            title = .imageLimitUnlockConfirmTitle
            message = .imageLimitUnlockConfirmMessage(cost: quote.offer.costGP)
            actionTitle = .imageLimitUnlockConfirmAction
        }
        return ConfirmationDialogState {
            TextState(localized: title)
        } actions: {
            ButtonState(role: .destructive, action: .confirmPurchase(quote)) {
                TextState(localized: actionTitle)
            }
            ButtonState(role: .cancel) {
                TextState(localized: .RLocalizable.cancel)
            }
        } message: {
            TextState(localized: message)
        }
    }
}

public nonisolated extension LocalizedStringResource {
    enum ImageLimit {
        public static var resetButton: LocalizedStringResource { .imageLimitResetButton }
        public static var unlockButton: LocalizedStringResource { .imageLimitUnlockButton }
        public static var purchaseSucceeded: LocalizedStringResource { .imageLimitPurchaseSucceeded }
        public static var readerSignedOutNote: LocalizedStringResource { .imageLimitReaderSignedOutNote }
        public static var readerUnavailableNote: LocalizedStringResource { .imageLimitReaderUnavailableNote }
        public static var readerSolutionSignedIn: LocalizedStringResource { .imageLimitReaderSolutionSignedIn }
    }
}

private func captureStatus(
    _ operation: () async throws(AppError) -> ImageLimitStatus
) async -> Result<ImageLimitStatus, AppError> {
    do throws(AppError) {
        return .success(try await operation())
    } catch {
        return .failure(error)
    }
}

private func captureQuote(
    _ operation: () async throws(AppError) -> ImageLimitPurchaseQuote
) async -> Result<ImageLimitPurchaseQuote, AppError> {
    do throws(AppError) {
        return .success(try await operation())
    } catch {
        return .failure(error)
    }
}

private func capturePurchase(
    _ operation: () async throws(ImageLimitPurchaseError) -> ImageLimitStatus
) async -> Result<ImageLimitStatus, ImageLimitPurchaseError> {
    do throws(ImageLimitPurchaseError) {
        return .success(try await operation())
    } catch {
        return .failure(error)
    }
}
