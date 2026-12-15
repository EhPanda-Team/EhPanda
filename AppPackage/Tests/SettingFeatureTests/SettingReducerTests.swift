import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import EhSettingClient
import Foundation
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
