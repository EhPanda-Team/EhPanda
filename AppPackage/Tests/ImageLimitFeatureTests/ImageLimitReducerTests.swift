import AppComponents
import AppModels
import ComposableArchitecture
import Foundation
import ImageLimitClient
@testable import ImageLimitFeature
import Resources
import Testing
import TestingSupport

@MainActor
@Suite(.isolatedAppStorage)
struct ImageLimitReducerTests {
    @Test(arguments: [
        ImageLimitMode.accountBased(
            used: 1_240,
            limit: 5_000,
            resetOffer: ImageLimitPurchaseOffer(
                kind: .resetLimit,
                costGP: 1_240,
                formFieldName: "reset_imagelimit",
                formFieldValue: "Reset Quota"
            )
        ),
        ImageLimitMode.accountBased(
            used: 5_120,
            limit: 5_000,
            resetOffer: ImageLimitPurchaseOffer(
                kind: .resetLimit,
                costGP: 5_120,
                formFieldName: "reset_imagelimit",
                formFieldValue: "Reset Quota"
            )
        ),
        ImageLimitMode.ipBased(isRestricted: false, unlockOffer: nil),
        ImageLimitMode.ipBased(
            isRestricted: true,
            unlockOffer: ImageLimitPurchaseOffer(
                kind: .unlock24Hours,
                costGP: 2_000,
                formFieldName: "reset_imagelimit",
                formFieldValue: "24-Hour Unlock"
            )
        ),
        ImageLimitMode.unlimited
    ])
    func initialRefreshLoadsAllModesCleanly(mode: ImageLimitMode) async {
        let expectedStatus = ImageLimitStatus(
            mode: mode,
            balances: ImageLimitBalances(galleryPoints: 25_000, credits: 10_000, creditsPerThousandGP: 200)
        )
        let store = TestStore(
            initialState: ImageLimitReducer.State(),
            reducer: ImageLimitReducer.init
        ) {
            $0.imageLimitClient.fetchStatus = { host in
                #expect(host == .ehentai)
                return expectedStatus
            }
        }

        await store.send(.refresh(host: .ehentai)) {
            $0.activeHost = .ehentai
            $0.loadState = .loading
            $0.isRefreshing = false
        }
        await store.receive(.fetchStatusDone(.success(expectedStatus))) {
            $0.loadState = .loaded(expectedStatus)
        }
        await store.receive(.delegate(.statusLoaded(expectedStatus)))
    }

    @Test
    func initialFailureShowsFailedStateAndRetryRecovers() async {
        let recovered = ImageLimitStatus(
            mode: .accountBased(used: 500, limit: 5_000, resetOffer: nil),
            balances: ImageLimitBalances(galleryPoints: 10_000, credits: 0)
        )
        let attempts = LockIsolated(0)
        let store = TestStore(
            initialState: ImageLimitReducer.State(),
            reducer: ImageLimitReducer.init
        ) {
            $0.imageLimitClient.fetchStatus = { (_) async throws(AppError) -> ImageLimitStatus in
                let next = attempts.withValue { value in
                    value += 1
                    return value
                }
                if next == 1 {
                    throw .networkingFailed
                }
                return recovered
            }
        }

        await store.send(.refresh(host: .exhentai)) {
            $0.activeHost = .exhentai
            $0.loadState = .loading
        }
        await store.receive(.fetchStatusDone(.failure(.networkingFailed))) {
            $0.loadState = .failed(.networkingFailed)
        }

        await store.send(.refresh(host: .exhentai)) {
            $0.loadState = .loading
        }
        await store.receive(.fetchStatusDone(.success(recovered))) {
            $0.loadState = .loaded(recovered)
        }
        await store.receive(.delegate(.statusLoaded(recovered)))
    }

    @Test
    func subsequentRefreshFailurePreservesLoadedSnapshotWithoutFlashingZeros() async {
        let initial = ImageLimitStatus(
            mode: .accountBased(used: 1_240, limit: 5_000, resetOffer: nil),
            balances: ImageLimitBalances(galleryPoints: 12_000, credits: 4_000, creditsPerThousandGP: 200)
        )
        let store = TestStore(
            initialState: ImageLimitReducer.State(loadState: .loaded(initial)),
            reducer: ImageLimitReducer.init
        ) {
            $0.imageLimitClient.fetchStatus = { (_) async throws(AppError) -> ImageLimitStatus in
                throw .networkingFailed
            }
        }

        await store.send(.refresh(host: .ehentai)) {
            $0.isRefreshing = true
        }
        await store.receive(.fetchStatusDone(.failure(.networkingFailed))) {
            $0.isRefreshing = false
        }
        #expect(store.state.loadState == .loaded(initial))
    }

    @Test
    func purchaseButtonRereadsLiveCostBeforeOpeningConfirmationDialog() async {
        let staleOffer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 1_240,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )
        let initial = ImageLimitStatus(
            mode: .accountBased(used: 1_240, limit: 5_000, resetOffer: staleOffer),
            balances: ImageLimitBalances(galleryPoints: 25_000, credits: 10_000, creditsPerThousandGP: 200)
        )
        let liveOffer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 2_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )
        let liveStatus = ImageLimitStatus(
            mode: .accountBased(used: 2_000, limit: 5_000, resetOffer: liveOffer),
            balances: initial.balances
        )
        let liveQuote = ImageLimitPurchaseQuote(status: liveStatus, offer: liveOffer)

        let store = TestStore(
            initialState: ImageLimitReducer.State(loadState: .loaded(initial)),
            reducer: ImageLimitReducer.init
        ) {
            $0.imageLimitClient.fetchPurchaseQuote = { host, kind in
                #expect(host == .ehentai)
                #expect(kind == .resetLimit)
                return liveQuote
            }
            // purchaseResetOrUnlock intentionally remains unimplemented while opening or cancelling.
        }

        await store.send(.purchaseButtonTapped) {
            $0.isPreparingPurchase = true
        }
        await store.receive(.fetchPurchaseQuoteDone(.success(liveQuote))) {
            $0.isPreparingPurchase = false
            $0.loadState = .loaded(liveStatus)
            $0.confirmationDialog = ConfirmationDialogState {
                TextState(localized: .imageLimitResetConfirmTitle)
            } actions: {
                ButtonState(role: .destructive, action: .confirmPurchase(liveQuote)) {
                    TextState(localized: .imageLimitResetConfirmAction)
                }
                ButtonState(role: .cancel) {
                    TextState(localized: .RLocalizable.cancel)
                }
            } message: {
                TextState(localized: .imageLimitResetConfirmMessage(cost: 2_000))
            }
        }

        await store.send(.confirmationDialog(.dismiss)) {
            $0.confirmationDialog = nil
        }
    }

    @Test
    func purchaseButtonSuppressesDialogWhenLiveRereadShowsInsufficientFunds() async {
        let initialOffer = ImageLimitPurchaseOffer(
            kind: .unlock24Hours,
            costGP: 2_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "24-Hour Unlock"
        )
        let initial = ImageLimitStatus(
            mode: .ipBased(isRestricted: true, unlockOffer: initialOffer),
            balances: ImageLimitBalances(galleryPoints: 2_500, credits: 0, creditsPerThousandGP: 200)
        )
        let liveOffer = ImageLimitPurchaseOffer(
            kind: .unlock24Hours,
            costGP: 5_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "24-Hour Unlock"
        )
        let liveStatus = ImageLimitStatus(
            mode: .ipBased(isRestricted: true, unlockOffer: liveOffer),
            balances: ImageLimitBalances(galleryPoints: 1_000, credits: 0, creditsPerThousandGP: 200)
        )
        let liveQuote = ImageLimitPurchaseQuote(status: liveStatus, offer: liveOffer)

        let store = TestStore(
            initialState: ImageLimitReducer.State(loadState: .loaded(initial)),
            reducer: ImageLimitReducer.init
        ) {
            $0.imageLimitClient.fetchPurchaseQuote = { _, _ in liveQuote }
        }

        await store.send(.purchaseButtonTapped) {
            $0.isPreparingPurchase = true
        }
        await store.receive(.fetchPurchaseQuoteDone(.success(liveQuote))) {
            $0.isPreparingPurchase = false
            $0.loadState = .loaded(liveStatus)
            $0.confirmationDialog = nil
        }
        #expect(liveStatus.hasInsufficientFunds)
    }

    @Test
    func destructiveConfirmSpendsOnceAndUpdatesStatusInPlace() async {
        let offer = ImageLimitPurchaseOffer(
            kind: .unlock24Hours,
            costGP: 2_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "24-Hour Unlock"
        )
        let initial = ImageLimitStatus(
            mode: .ipBased(isRestricted: true, unlockOffer: offer),
            balances: ImageLimitBalances(galleryPoints: 10_000, credits: 500, creditsPerThousandGP: 200)
        )
        let quote = ImageLimitPurchaseQuote(status: initial, offer: offer)
        let updated = ImageLimitStatus(
            mode: .ipBased(isRestricted: false, unlockOffer: nil),
            balances: ImageLimitBalances(galleryPoints: 8_000, credits: 500, creditsPerThousandGP: 200)
        )
        let purchaseCalls = LockIsolated(0)

        let store = TestStore(
            initialState: ImageLimitReducer.State(loadState: .loaded(initial)),
            reducer: ImageLimitReducer.init
        ) {
            $0.imageLimitClient.fetchPurchaseQuote = { _, _ in quote }
            $0.imageLimitClient.purchaseResetOrUnlock = { host, passedQuote in
                #expect(host == .ehentai)
                #expect(passedQuote == quote)
                purchaseCalls.withValue({ $0 += 1 })
                return updated
            }
        }

        await store.send(.purchaseButtonTapped) {
            $0.isPreparingPurchase = true
        }
        await store.receive(.fetchPurchaseQuoteDone(.success(quote))) {
            $0.isPreparingPurchase = false
            $0.confirmationDialog = ConfirmationDialogState {
                TextState(localized: .imageLimitUnlockConfirmTitle)
            } actions: {
                ButtonState(role: .destructive, action: .confirmPurchase(quote)) {
                    TextState(localized: .imageLimitUnlockConfirmAction)
                }
                ButtonState(role: .cancel) {
                    TextState(localized: .RLocalizable.cancel)
                }
            } message: {
                TextState(localized: .imageLimitUnlockConfirmMessage(cost: 2_000))
            }
        }

        await store.send(.confirmationDialog(.presented(.confirmPurchase(quote)))) {
            $0.confirmationDialog = nil
            $0.isPurchasing = true
        }
        await store.receive(.purchaseDone(kind: .unlock24Hours, .success(updated))) {
            $0.isPurchasing = false
            $0.loadState = .loaded(updated)
        }
        await store.receive(.delegate(.purchaseSucceeded(.unlock24Hours, updated)))
        #expect(purchaseCalls.value == 1)
    }

    @Test
    func failedPurchasePreservesBalancesAndSurfacesSiteRefusalReason() async {
        let offer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 5_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )
        let initial = ImageLimitStatus(
            mode: .accountBased(used: 5_000, limit: 5_000, resetOffer: offer),
            balances: ImageLimitBalances(galleryPoints: 4_000, credits: 1_000, creditsPerThousandGP: 200)
        )
        let quote = ImageLimitPurchaseQuote(status: initial, offer: offer)

        let store = TestStore(
            initialState: ImageLimitReducer.State(
                loadState: .loaded(initial),
                confirmationDialog: ConfirmationDialogState {
                    TextState(localized: .imageLimitResetConfirmTitle)
                } actions: {
                    ButtonState(role: .destructive, action: .confirmPurchase(quote)) {
                        TextState(localized: .imageLimitResetConfirmAction)
                    }
                }
            ),
            reducer: ImageLimitReducer.init
        ) {
            $0.imageLimitClient.purchaseResetOrUnlock = { (_, _) async throws(ImageLimitPurchaseError) in
                throw .siteRefused("Cooldown active.")
            }
        }

        await store.send(.confirmationDialog(.presented(.confirmPurchase(quote)))) {
            $0.confirmationDialog = nil
            $0.isPurchasing = true
        }
        await store.receive(.purchaseDone(kind: .resetLimit, .failure(.siteRefused("Cooldown active.")))) {
            $0.isPurchasing = false
        }
        await store.receive(
            .delegate(
                .purchaseFailed(
                    title: .imageLimitPurchaseFailedTitle,
                    message: .imageLimitPurchaseFailedWithReason("Cooldown active.")
                )
            )
        )
        #expect(store.state.loadState == .loaded(initial))
    }

    @Test
    func resetForSignedOutCancelsInFlightFetchAndClearsState() async {
        let store = TestStore(
            initialState: ImageLimitReducer.State(),
            reducer: ImageLimitReducer.init
        ) {
            $0.imageLimitClient.fetchStatus = { (_) async throws(AppError) -> ImageLimitStatus in
                do {
                    try await Task.sleep(for: .seconds(60))
                } catch {
                    throw .unknown
                }
                return ImageLimitStatus(
                    mode: .unlimited,
                    balances: ImageLimitBalances(galleryPoints: 0, credits: 0)
                )
            }
        }

        await store.send(.refresh(host: .ehentai)) {
            $0.loadState = .loading
        }
        await store.send(.resetForSignedOut) {
            $0.loadState = .idle
            $0.isRefreshing = false
            $0.isPreparingPurchase = false
            $0.isPurchasing = false
            $0.confirmationDialog = nil
        }
    }
}
