import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import EhSettingClient
import Foundation
import LibraryClient
@testable import SettingFeature
import Sharing
import Testing
import TestingSupport

// @MainActor sits on members, never on this type: TCA's `TestStore.init` and `.state` are
// main-actor-isolated, so every store-driving case needs it. Annotating the type instead would
// make the suite's protocol conformances main-actor-isolated too (see 11-22-SUMMARY.md).
// Any case left unannotated is deliberately free to run off the main actor.
@Suite(.isolatedAppStorage)
struct SettingReducerTests {
    @MainActor
    @Test
    func selectedProfileWriteUsesOriginatingHostAfterSharedHostChanges() async {
        let cookieClient = CookieClient.testing()
        let store = makeStore(cookieClient: cookieClient)
        let response = VerifyEhProfileResponse(profileValue: 7, isProfileNotFound: false)
        store.state.$setting.withLock({ $0.galleryHost = .exhentai })

        await store.send(.fetchEhProfileIndexDone(host: .ehentai, result: .success(response)))
        await store.finish()

        #expect(cookieClient.cookies(for: GalleryHost.ehentai.url).map(\.value) == ["7"])
        #expect(cookieClient.cookies(for: GalleryHost.exhentai.url).isEmpty)
    }

    @MainActor
    @Test
    func defaultProfileCreationUsesOriginatingHostAfterSharedHostChanges() async {
        let requests = LockIsolated<[ProfileRequest]>([])
        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.performProfileAction = { (host, action, name, set) async throws(AppError) -> EhSetting in
            requests.withValue({ $0.append(ProfileRequest(host: host, action: action, name: name, set: set)) })
            return .empty
        }
        let store = makeStore(cookieClient: .noop, ehSettingClient: ehSettingClient)
        let response = VerifyEhProfileResponse(profileValue: nil, isProfileNotFound: true)
        store.state.$setting.withLock({ $0.galleryHost = .exhentai })

        await store.send(.fetchEhProfileIndexDone(host: .ehentai, result: .success(response)))
        await store.receive(\.createDefaultEhProfile, .ehentai)
        // The effect asks the site, through the stubbed client, to create the default profile; it answers at once
        // and sends nothing back, so finishing the store ends it.
        await store.finish()

        #expect(requests.value == [ProfileRequest(host: .ehentai, action: .create, name: "EhPanda", set: nil)])
    }

    @MainActor
    @Test
    func logoutClearsSharedFavoriteMarksAlongsideUserAndCookies() async throws {
        let inMemoryStorage = InMemoryStorage()
        let cookieClient = CookieClient.testing(memberID: "member-fixture", passHash: "pass-fixture")
        var state = withDependencies {
            $0.defaultInMemoryStorage = inMemoryStorage
        } operation: {
            SettingReducer.State()
        }
        state.$user.withLock({ $0.displayName = "Member" })
        state.$favoriteMarks.withLock({ $0 = ["101": .favorited(2), "202": .notFavorited] })
        state.path.append(.account(.init()))
        let accountID = try #require(state.path.ids.first)

        let store = TestStore(initialState: state, reducer: SettingReducer.init) {
            $0.defaultInMemoryStorage = inMemoryStorage
            $0.analyticsClient = .noop
            $0.cookieClient = cookieClient
            $0.ehSettingClient = .unimplemented
            $0.libraryClient = .noop
        }

        await store.send(.path(.element(id: accountID, action: .account(.onLogoutConfirmButtonTapped)))) {
            $0.$user.withLock({ $0 = User() })
            $0.$favoriteMarks.withLock({ $0.removeAll() })
        }
        await store.finish()

        #expect(store.state.user == User())
        #expect(store.state.favoriteMarks.isEmpty)
        #expect(cookieClient.cookies(for: GalleryHost.ehentai.url).isEmpty)
    }

    /// One profile request as the site received it.
    private struct ProfileRequest: Equatable, Sendable {
        let host: GalleryHost
        let action: EhProfileAction?
        let name: String?
        let set: Int?
    }

    @MainActor
    private func makeStore(
        cookieClient: CookieClient,
        ehSettingClient: EhSettingClient = .unimplemented
    ) -> TestStoreOf<SettingReducer> {
        let state = SettingReducer.State()
        state.$setting.withLock({ $0.galleryHost = .ehentai })
        return TestStore(initialState: state, reducer: SettingReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = cookieClient
            $0.ehSettingClient = ehSettingClient
        }
    }
}
