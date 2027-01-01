import AnalyticsClient
import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import Foundation
import HapticsClient
import ImageLimitClient
@testable import ImageLimitFeature
@testable import SettingFeature
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct AccountImageLimitTests {
    @MainActor
    @Test
    func signedOutAccountMakesZeroImageLimitRequests() async {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        var cookieClient = CookieClient.testing()
        cookieClient.cookiesDidChange = { stream }

        let store = TestStore(
            initialState: AccountSettingReducer.State(),
            reducer: AccountSettingReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.cookieClient = cookieClient
            $0.imageLimitClient = .unimplemented
        }

        await store.send(.onPresented)
        await store.receive(\.loadCookies) {
            $0.ehCookiesState = cookieClient.loadCookiesState(host: .ehentai)
            $0.exCookiesState = cookieClient.loadCookiesState(host: .exhentai)
        }
        #expect(store.state.imageLimit.loadState == .idle)

        await store.send(.galleryHostChanged(.exhentai)) {
            $0.$setting.withLock({ $0.galleryHost = .exhentai })
        }
        await store.receive(\.delegate.galleryHostChanged)
        #expect(store.state.imageLimit.loadState == .idle)

        continuation.finish()
        await store.finish()
    }

    @MainActor
    @Test
    func signedInAppearRefreshesImageLimitAndHostSwitchUpdates() async {
        let fetchedHosts = LockIsolated<[GalleryHost]>([])
        let ehentaiStatus = ImageLimitStatus(
            mode: .accountBased(used: 1_240, limit: 5_000, resetOffer: nil),
            balances: ImageLimitBalances(galleryPoints: 20_000, credits: 5_000, creditsPerThousandGP: 200)
        )
        let exhentaiStatus = ImageLimitStatus(
            mode: .accountBased(used: 2_000, limit: 5_000, resetOffer: nil),
            balances: ImageLimitBalances(galleryPoints: 20_000, credits: 5_000, creditsPerThousandGP: 200)
        )
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        var cookieClient = CookieClient.testing(memberID: "member-1", passHash: "hash-1")
        cookieClient.cookiesDidChange = { stream }

        let store = TestStore(
            initialState: AccountSettingReducer.State(),
            reducer: AccountSettingReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.cookieClient = cookieClient
            $0.imageLimitClient.fetchStatus = { host in
                fetchedHosts.withValue({ $0.append(host) })
                return host == .ehentai ? ehentaiStatus : exhentaiStatus
            }
        }

        await store.send(.onPresented) {
            $0.wasLoggedIn = true
        }
        await store.receive(\.loadCookies) {
            $0.ehCookiesState = cookieClient.loadCookiesState(host: .ehentai)
            $0.exCookiesState = cookieClient.loadCookiesState(host: .exhentai)
        }
        await store.receive(\.imageLimit.refresh) {
            $0.imageLimit.loadState = .loading
        }
        await store.receive(\.imageLimit.fetchStatusDone.success) {
            $0.imageLimit.loadState = .loaded(ehentaiStatus)
        }
        await store.receive(\.imageLimit.delegate.statusLoaded)

        await store.send(.galleryHostChanged(.exhentai)) {
            $0.$setting.withLock({ $0.galleryHost = .exhentai })
        }
        await store.receive(\.delegate.galleryHostChanged)
        await store.receive(\.imageLimit.refresh) {
            $0.imageLimit.activeHost = .exhentai
            $0.imageLimit.isRefreshing = true
        }
        await store.receive(\.imageLimit.fetchStatusDone.success) {
            $0.imageLimit.isRefreshing = false
            $0.imageLimit.loadState = .loaded(exhentaiStatus)
        }
        await store.receive(\.imageLimit.delegate.statusLoaded)

        #expect(fetchedHosts.value == [.ehentai, .exhentai])
        continuation.finish()
        await store.finish()
    }

    @MainActor
    @Test
    func loginTransitionRefreshesAndLogoutCancelsAndResets() async {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        var cookieClient = CookieClient.testing()
        cookieClient.cookiesDidChange = { stream }
        let loadedStatus = ImageLimitStatus(
            mode: .ipBased(isRestricted: false, unlockOffer: nil),
            balances: ImageLimitBalances(galleryPoints: 50_000, credits: 10_000, creditsPerThousandGP: 200)
        )

        let store = TestStore(
            initialState: AccountSettingReducer.State(),
            reducer: AccountSettingReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.cookieClient = cookieClient
            $0.imageLimitClient.fetchStatus = { _ in loadedStatus }
        }

        await store.send(.onPresented)
        await store.receive(\.loadCookies) {
            $0.ehCookiesState = cookieClient.loadCookiesState(host: .ehentai)
            $0.exCookiesState = cookieClient.loadCookiesState(host: .exhentai)
        }
        #expect(store.state.imageLimit.loadState == .idle)

        cookieClient.setOrEditCookie(
            for: GalleryHost.ehentai.url,
            key: Defaults.Cookie.ipbMemberId,
            value: "12345"
        )
        cookieClient.setOrEditCookie(
            for: GalleryHost.ehentai.url,
            key: Defaults.Cookie.ipbPassHash,
            value: "0123456789abcdef0123456789abcdef"
        )
        continuation.yield(())

        await store.receive(\.loadCookies) {
            $0.wasLoggedIn = true
            $0.ehCookiesState = cookieClient.loadCookiesState(host: .ehentai)
            $0.exCookiesState = cookieClient.loadCookiesState(host: .exhentai)
        }
        await store.receive(\.imageLimit.refresh) {
            $0.imageLimit.loadState = .loading
        }
        await store.receive(\.imageLimit.fetchStatusDone.success) {
            $0.imageLimit.loadState = .loaded(loadedStatus)
        }
        await store.receive(\.imageLimit.delegate.statusLoaded)

        cookieClient.clearAll()
        continuation.yield(())

        await store.receive(\.loadCookies) {
            $0.wasLoggedIn = false
            $0.ehCookiesState = cookieClient.loadCookiesState(host: .ehentai)
            $0.exCookiesState = cookieClient.loadCookiesState(host: .exhentai)
        }
        await store.receive(\.imageLimit.resetForSignedOut) {
            $0.imageLimit.loadState = .idle
        }

        continuation.finish()
        await store.finish()
    }

    @MainActor
    @Test
    func purchaseDelegatesEmitToastsHapticsAndSyncUserBalances() async {
        let feedback = LockIsolated<[HapticNotification]>([])
        let offer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 5_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )
        let initialStatus = ImageLimitStatus(
            mode: .accountBased(used: 5_000, limit: 5_000, resetOffer: offer),
            balances: ImageLimitBalances(galleryPoints: 12_000, credits: 3_000, creditsPerThousandGP: 200)
        )
        let updatedStatus = ImageLimitStatus(
            mode: .accountBased(used: 0, limit: 5_000, resetOffer: nil),
            balances: ImageLimitBalances(galleryPoints: 7_000, credits: 3_000, creditsPerThousandGP: 200)
        )
        let quote = ImageLimitPurchaseQuote(status: initialStatus, offer: offer)

        let store = TestStore(
            initialState: AccountSettingReducer.State(),
            reducer: AccountSettingReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.cookieClient = .testing(memberID: "12345", passHash: "0123456789abcdef0123456789abcdef")
            $0.hapticsClient = HapticsClient(
                generateFeedback: { _ in },
                generateNotificationFeedback: { type in
                    feedback.withValue({ $0.append(type) })
                }
            )
        }

        await store.send(.imageLimit(.delegate(.purchaseSucceeded(.resetLimit, updatedStatus)))) {
            $0.toast = .success(caption: .ImageLimit.purchaseSucceeded)
            $0.$user.withLock {
                $0.galleryPoints = "7000"
                $0.credits = "3000"
            }
        }

        let failureTitle: LocalizedStringResource = .imageLimitPurchaseFailedTitle
        let failureMessage: LocalizedStringResource = .imageLimitPurchaseFailedWithReason("Cooldown active.")
        await store.send(
            .imageLimit(.delegate(.purchaseFailed(title: failureTitle, message: failureMessage)))
        ) {
            $0.toast = .error(title: failureTitle, caption: failureMessage)
        }

        // Verify confirmation-driven purchase failure preserves balances cleanly.
        var failureInitialState = AccountSettingReducer.State()
        failureInitialState.ehCookiesState = .empty(.ehentai)
        failureInitialState.exCookiesState = .empty(.exhentai)
        let failureStore = TestStore(
            initialState: failureInitialState,
            reducer: AccountSettingReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.cookieClient = .testing(memberID: "12345", passHash: "0123456789abcdef0123456789abcdef")
            $0.hapticsClient = HapticsClient(
                generateFeedback: { _ in },
                generateNotificationFeedback: { type in
                    feedback.withValue({ $0.append(type) })
                }
            )
            $0.imageLimitClient.purchaseResetOrUnlock = { (_, _) async throws(ImageLimitPurchaseError) in
                throw .siteRefused("Cooldown active.")
            }
        }
        failureStore.exhaustivity = .off
        await failureStore.send(.imageLimit(.fetchStatusDone(.success(initialStatus))))
        await failureStore.send(
            .imageLimit(.purchaseDone(kind: .resetLimit, .failure(.siteRefused("Cooldown active."))))
        )
        await failureStore.receive(\.imageLimit.delegate.purchaseFailed)
        await failureStore.finish()

        #expect(failureStore.state.imageLimit.loadedStatus == initialStatus)
        #expect(feedback.value == [.success, .error, .error])
        _ = quote
    }
}
