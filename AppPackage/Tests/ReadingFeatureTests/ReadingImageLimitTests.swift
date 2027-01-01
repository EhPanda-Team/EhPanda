import AnalyticsClient
import AppLaunchAutomationClient
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import Foundation
import HapticsClient
import ImageLimitClient
@testable import ImageLimitFeature
@testable import ReadingFeature
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct ReadingImageLimitTests {
    private static let gallery = Gallery(
        gid: "42",
        token: "abc123",
        title: "Limit Gallery",
        rating: 4.5,
        tags: [],
        category: .doujinshi,
        pageCount: 12,
        postedDate: Date(timeIntervalSince1970: 0),
        coverURL: nil,
        galleryURL: URL(string: "https://e-hentai.org/g/42/abc123/")
    )

    @MainActor
    @Test
    func webImageFailedSeparatesImageLimitReachedFromGenericErrorAndProbesOnlyWhenSignedIn() async {
        let signedOutStore = makeStore(
            cookieClient: .testing(),
            imageLimitClient: .unimplemented
        )
        await signedOutStore.send(.onWebImageFailed(3, .imageLimitReached)) {
            $0.imageURLLoadingStates[3] = .failed(.imageLimitReached)
            $0.surfacedErrorKinds = [.imageLimitReached]
        }
        await signedOutStore.send(.onWebImageFailed(4, .webImageFailed)) {
            $0.imageURLLoadingStates[4] = .failed(.webImageFailed)
            $0.surfacedErrorKinds = [.imageLimitReached, .webImageFailed]
        }
        await signedOutStore.finish()

        let fetchCount = LockIsolated(0)
        let expectedStatus = ImageLimitStatus(
            mode: .accountBased(used: 5_000, limit: 5_000, resetOffer: nil),
            balances: ImageLimitBalances(galleryPoints: 20_000, credits: 5_000, creditsPerThousandGP: 200)
        )
        var signedInLimitClient = ImageLimitClient.unimplemented
        signedInLimitClient.fetchStatus = { host in
            #expect(host == .ehentai)
            fetchCount.withValue({ $0 += 1 })
            return expectedStatus
        }

        let signedInStore = makeStore(
            cookieClient: .testing(memberID: "member-1", passHash: "0123456789abcdef0123456789abcdef"),
            imageLimitClient: signedInLimitClient
        )
        await signedInStore.send(.onWebImageFailed(3, .imageLimitReached)) {
            $0.imageURLLoadingStates[3] = .failed(.imageLimitReached)
            $0.surfacedErrorKinds = [.imageLimitReached]
        }
        await signedInStore.receive(\.imageLimit.refreshIfIdle)
        await signedInStore.receive(\.imageLimit.refresh) {
            $0.imageLimit.loadState = .loading
        }
        await signedInStore.receive(\.imageLimit.fetchStatusDone.success) {
            $0.imageLimit.loadState = .loaded(expectedStatus)
        }
        await signedInStore.receive(\.imageLimit.delegate.statusLoaded)

        // Second blocked page must not re-fetch while already loaded.
        await signedInStore.send(.onWebImageFailed(4, .imageLimitReached)) {
            $0.imageURLLoadingStates[4] = .failed(.imageLimitReached)
        }
        await signedInStore.receive(\.imageLimit.refreshIfIdle)
        #expect(fetchCount.value == 1)
    }

    @MainActor
    @Test
    func purchaseFromBlockedPageStopsAutoPlayGuardsInputsAndReloadsTargetPageOnce() async throws {
        let offer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 5_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )
        let limitedStatus = ImageLimitStatus(
            mode: .accountBased(used: 5_000, limit: 5_000, resetOffer: offer),
            balances: ImageLimitBalances(galleryPoints: 25_000, credits: 10_000, creditsPerThousandGP: 200)
        )
        let updatedStatus = ImageLimitStatus(
            mode: .accountBased(used: 0, limit: 5_000, resetOffer: nil),
            balances: ImageLimitBalances(galleryPoints: 20_000, credits: 10_000, creditsPerThousandGP: 200)
        )
        let quote = ImageLimitPurchaseQuote(status: limitedStatus, offer: offer)
        let purchaseCalls = LockIsolated(0)

        var state = ReadingReducer.State(gallery: Self.gallery)
        state.isReaderPresented = true
        state.setting.turnsPagesWithVolumeButtons = true
        state.imageURLs[6] = try #require(URL(string: "https://ehgt.org/h/abc/page6.jpg"))
        state.imageURLs[7] = try #require(URL(string: "https://ehgt.org/h/abc/page7.jpg"))
        state.imageURLLoadingStates[6] = .failed(.imageLimitReached)
        state.imageURLLoadingStates[8] = .failed(.imageLimitReached)
        state.imageLimit = ImageLimitReducer.State(loadState: .loaded(limitedStatus))
        let initialRefreshID = state.forceRefreshID

        var limitClient = ImageLimitClient.unimplemented
        limitClient.fetchPurchaseQuote = { _, _ in quote }
        limitClient.purchaseResetOrUnlock = { _, _ in
            purchaseCalls.withValue({ $0 += 1 })
            return updatedStatus
        }

        let store = makeStore(
            initialState: state,
            cookieClient: .testing(memberID: "member-1", passHash: "0123456789abcdef0123456789abcdef"),
            imageLimitClient: limitClient
        )

        #expect(store.state.shouldObserveVolumeButtons)
        #expect(!store.state.hasActiveModalOrDialog)

        await store.send(.imageLimitPurchaseTapped(page: 6, visiblePages: [6])) {
            $0.pendingLimitReloadPages = [6]
            $0.autoPlayInterruptCount = 1
        }
        await store.receive(\.imageLimit.purchaseButtonTapped) {
            $0.imageLimit.isPreparingPurchase = true
        }
        await store.receive(\.imageLimit.fetchPurchaseQuoteDone.success) {
            $0.imageLimit.isPreparingPurchase = false
            $0.imageLimit.confirmationDialog = ConfirmationDialogState {
                TextState(localized: .imageLimitResetConfirmTitle)
            } actions: {
                ButtonState(role: .destructive, action: .confirmPurchase(quote)) {
                    TextState(localized: .imageLimitResetConfirmAction)
                }
                ButtonState(role: .cancel) {
                    TextState(localized: .RLocalizable.cancel)
                }
            } message: {
                TextState(localized: .imageLimitResetConfirmMessage(cost: 5_000))
            }
        }

        #expect(!store.state.shouldObserveVolumeButtons)
        #expect(store.state.hasActiveModalOrDialog)

        await store.send(.imageLimit(.confirmationDialog(.presented(.confirmPurchase(quote))))) {
            $0.imageLimit.confirmationDialog = nil
            $0.imageLimit.isPurchasing = true
        }
        await store.receive(\.imageLimit.purchaseDone.success) {
            $0.imageLimit.isPurchasing = false
            $0.imageLimit.loadState = .loaded(updatedStatus)
        }
        await store.receive(\.imageLimit.delegate.purchaseSucceeded) {
            $0.toast = .success(caption: .ImageLimit.purchaseSucceeded)
            $0.pendingLimitReloadPages = []
        }
        await store.receive(\.reloadLimitBlockedPage, 6) {
            $0.imageURLLoadingStates[6] = .idle
            $0.pageReloadTokens[6] = 1
        }
        await store.finish()

        #expect(purchaseCalls.value == 1)
        #expect(store.state.forceRefreshID == initialRefreshID)
        #expect(store.state.pageReloadTokens[7] == nil)
        #expect(store.state.imageURLLoadingStates[8] == .failed(.imageLimitReached))
        #expect(store.state.shouldObserveVolumeButtons)

        // If the single reload still hits imageLimitReached, no auto-retry or auto-spend occurs.
        await store.send(.onWebImageFailed(6, .imageLimitReached)) {
            $0.imageURLLoadingStates[6] = .failed(.imageLimitReached)
        }
        await store.receive(\.imageLimit.refreshIfIdle)
        await store.finish()
        #expect(purchaseCalls.value == 1)
    }

    @MainActor
    @Test
    func postPurchaseReloadClears509URLAndRefetchesPageOnce() async throws {
        var state = ReadingReducer.State(gallery: Self.gallery)
        state.imageURLs[6] = try #require(URL(string: "https://ehgt.org/g/509s.gif"))
        state.imageURLLoadingStates[6] = .failed(.imageLimitReached)
        let store = makeStore(
            initialState: state,
            cookieClient: .testing(memberID: "member-1", passHash: "0123456789abcdef0123456789abcdef"),
            imageLimitClient: .unimplemented
        )
        store.exhaustivity = .off(showSkippedAssertions: false)

        await store.send(.reloadLimitBlockedPage(6)) {
            $0.imageURLs[6] = nil
            $0.imageURLLoadingStates[6] = .idle
        }
        await store.receive(\.fetchImageURLs, 6)
        await store.receive(\.fetchThumbnailURLs, 6)
        await store.skipInFlightEffects(strict: false)
    }

    @MainActor
    @Test
    func dualPageSpreadReloadsBlockedVisiblePagesWithoutTouchingLoadedPartner() async throws {
        let offer = ImageLimitPurchaseOffer(
            kind: .unlock24Hours,
            costGP: 2_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "24-Hour Unlock"
        )
        let limitedStatus = ImageLimitStatus(
            mode: .ipBased(isRestricted: true, unlockOffer: offer),
            balances: ImageLimitBalances(galleryPoints: 10_000, credits: 0, creditsPerThousandGP: 200)
        )
        let updatedStatus = ImageLimitStatus(
            mode: .ipBased(isRestricted: false, unlockOffer: nil),
            balances: ImageLimitBalances(galleryPoints: 8_000, credits: 0, creditsPerThousandGP: 200)
        )
        let quote = ImageLimitPurchaseQuote(status: limitedStatus, offer: offer)

        var bothBlocked = ReadingReducer.State(gallery: Self.gallery)
        bothBlocked.imageURLs[6] = try #require(URL(string: "https://ehgt.org/h/abc/6.jpg"))
        bothBlocked.imageURLs[7] = try #require(URL(string: "https://ehgt.org/h/abc/7.jpg"))
        bothBlocked.imageURLs[8] = try #require(URL(string: "https://ehgt.org/h/abc/8.jpg"))
        bothBlocked.imageURLLoadingStates[6] = .failed(.imageLimitReached)
        bothBlocked.imageURLLoadingStates[7] = .failed(.imageLimitReached)
        bothBlocked.imageURLLoadingStates[8] = .failed(.imageLimitReached)
        bothBlocked.imageLimit = ImageLimitReducer.State(loadState: .loaded(limitedStatus))

        var limitClient = ImageLimitClient.unimplemented
        limitClient.fetchPurchaseQuote = { _, _ in quote }
        limitClient.purchaseResetOrUnlock = { _, _ in updatedStatus }

        let store = makeStore(
            initialState: bothBlocked,
            cookieClient: .testing(memberID: "member-1", passHash: "0123456789abcdef0123456789abcdef"),
            imageLimitClient: limitClient
        )
        await store.send(.imageLimitPurchaseTapped(page: 6, visiblePages: [6, 7])) {
            $0.pendingLimitReloadPages = [6, 7]
            $0.autoPlayInterruptCount = 1
        }
        await store.receive(\.imageLimit.purchaseButtonTapped) {
            $0.imageLimit.isPreparingPurchase = true
        }
        await store.receive(\.imageLimit.fetchPurchaseQuoteDone.success) {
            $0.imageLimit.isPreparingPurchase = false
            $0.imageLimit.confirmationDialog = ConfirmationDialogState {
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
        await store.send(.imageLimit(.confirmationDialog(.presented(.confirmPurchase(quote))))) {
            $0.imageLimit.confirmationDialog = nil
            $0.imageLimit.isPurchasing = true
        }
        await store.receive(\.imageLimit.purchaseDone.success) {
            $0.imageLimit.isPurchasing = false
            $0.imageLimit.loadState = .loaded(updatedStatus)
        }
        await store.receive(\.imageLimit.delegate.purchaseSucceeded) {
            $0.toast = .success(caption: .ImageLimit.purchaseSucceeded)
            $0.pendingLimitReloadPages = []
        }
        await store.receive(\.reloadLimitBlockedPage, 6) {
            $0.imageURLLoadingStates[6] = .idle
            $0.pageReloadTokens[6] = 1
        }
        await store.receive(\.reloadLimitBlockedPage, 7) {
            $0.imageURLLoadingStates[7] = .idle
            $0.pageReloadTokens[7] = 1
        }
        await store.finish()
        #expect(store.state.pageReloadTokens[8] == nil)

        // When partner page 6 is healthy and page 7 is blocked, reload ONLY page 7.
        var oneBlocked = bothBlocked
        oneBlocked.imageURLLoadingStates[6] = .idle
        let singleStore = makeStore(
            initialState: oneBlocked,
            cookieClient: .testing(memberID: "member-1", passHash: "0123456789abcdef0123456789abcdef"),
            imageLimitClient: limitClient
        )
        singleStore.exhaustivity = .off(showSkippedAssertions: false)
        await singleStore.send(.imageLimitPurchaseTapped(page: 7, visiblePages: [6, 7]))
        #expect(singleStore.state.pendingLimitReloadPages == [7])
        await singleStore.skipInFlightEffects(strict: false)
    }

    @MainActor
    @Test
    func failedPurchasePreservesBalancesEmitsToastAndTriggersZeroReloads() async {
        let offer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 5_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )
        let limitedStatus = ImageLimitStatus(
            mode: .accountBased(used: 5_000, limit: 5_000, resetOffer: offer),
            balances: ImageLimitBalances(galleryPoints: 2_000, credits: 0, creditsPerThousandGP: 200)
        )
        let quote = ImageLimitPurchaseQuote(status: limitedStatus, offer: offer)

        var state = ReadingReducer.State(gallery: Self.gallery)
        state.imageURLLoadingStates[6] = .failed(.imageLimitReached)
        state.pendingLimitReloadPages = [6]
        state.imageLimit = ImageLimitReducer.State(
            loadState: .loaded(limitedStatus),
            confirmationDialog: ConfirmationDialogState {
                TextState(localized: .imageLimitResetConfirmTitle)
            } actions: {
                ButtonState(role: .destructive, action: .confirmPurchase(quote)) {
                    TextState(localized: .imageLimitResetConfirmAction)
                }
            }
        )

        var limitClient = ImageLimitClient.unimplemented
        limitClient.purchaseResetOrUnlock = { (_, _) async throws(ImageLimitPurchaseError) in
            throw .siteRefused("Insufficient GP.")
        }

        let store = makeStore(
            initialState: state,
            cookieClient: .testing(memberID: "member-1", passHash: "0123456789abcdef0123456789abcdef"),
            imageLimitClient: limitClient
        )
        await store.send(.imageLimit(.confirmationDialog(.presented(.confirmPurchase(quote))))) {
            $0.imageLimit.confirmationDialog = nil
            $0.imageLimit.isPurchasing = true
        }
        await store.receive(\.imageLimit.purchaseDone.failure) {
            $0.imageLimit.isPurchasing = false
        }
        await store.receive(\.imageLimit.delegate.purchaseFailed) {
            $0.toast = .error(
                title: .imageLimitPurchaseFailedTitle,
                caption: .imageLimitPurchaseFailedWithReason("Insufficient GP.")
            )
        }
        await store.finish()

        #expect(store.state.imageLimit.loadedStatus == limitedStatus)
        #expect(store.state.pageReloadTokens.isEmpty)
        #expect(store.state.imageURLLoadingStates[6] == .failed(.imageLimitReached))
    }

    @MainActor
    private func makeStore(
        initialState: ReadingReducer.State? = nil,
        cookieClient: CookieClient,
        imageLimitClient: ImageLimitClient
    ) -> TestStoreOf<ReadingReducer> {
        let storage = InMemoryStorage()
        return withDependencies {
            $0.defaultInMemoryStorage = storage
        } operation: {
            let state = initialState ?? ReadingReducer.State(gallery: Self.gallery)
            return TestStore(
                initialState: state,
                reducer: ReadingReducer.init,
                withDependencies: {
                    $0.analyticsClient = .noop
                    $0.appLaunchAutomationClient = .none
                    $0.continuousClock = TestClock()
                    $0.cookieClient = cookieClient
                    $0.date = .constant(Date(timeIntervalSince1970: 1_000))
                    $0.defaultInMemoryStorage = storage
                    $0.downloadClient = .noop
                    $0.hapticsClient = .noop
                    $0.imageLimitClient = imageLimitClient
                }
            )
        }
    }
}
