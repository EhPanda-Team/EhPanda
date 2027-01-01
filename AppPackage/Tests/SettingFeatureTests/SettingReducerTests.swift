import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import EhSettingClient
import Foundation
import ImageLimitFeature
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
        let snapshot = SiteProfileSnapshot(
            ehSetting: .empty(ehProfiles: [EhProfile(value: 7, name: "EhPanda", isSelected: true)]),
            formFields: []
        )
        store.state.$setting.withLock({ $0.galleryHost = .exhentai })

        await store.send(
            .fetchEhProfileIndexDone(host: .ehentai, memberID: "member-fixture", result: .success(snapshot))
        )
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
        let cookieClient = CookieClient.testing(memberID: "member-fixture", passHash: "pass-fixture")
        let store = makeStore(cookieClient: cookieClient, ehSettingClient: ehSettingClient)
        let snapshot = SiteProfileSnapshot(
            ehSetting: .empty(ehProfiles: [EhProfile(value: 1, name: "Default", isSelected: true)]),
            formFields: []
        )
        store.state.$setting.withLock({ $0.galleryHost = .exhentai })

        await store.send(
            .fetchEhProfileIndexDone(host: .ehentai, memberID: "member-fixture", result: .success(snapshot))
        ) {
            $0.isSyncingEhProfile = true
        }
        await store.receive(\.createDefaultEhProfile)
        await store.receive(\.createDefaultEhProfileDone) {
            $0.isSyncingEhProfile = false
        }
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
        state.$siteProfileCopy.withLock {
            $0.setPending(
                PendingSiteProfileCopy(
                    memberID: "member-fixture",
                    sourceProfileValue: 1,
                    fields: [SiteProfileFormField(name: "vp", value: "")]
                ),
                for: .ehentai
            )
        }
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
            $0.$siteProfileCopy.withLock({ $0 = SiteProfileCopyState() })
        }
        await store.receive(\.macAccount.imageLimit.resetForSignedOut)
        await store.receive(\.path[id: accountID].account.imageLimit.resetForSignedOut)
        await store.finish()

        #expect(store.state.user == User())
        #expect(store.state.favoriteMarks.isEmpty)
        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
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
