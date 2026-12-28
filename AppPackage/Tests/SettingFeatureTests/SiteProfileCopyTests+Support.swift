import AnalyticsClient
import ApplicationClient
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import DFClient
import EhSettingClient
import FileClient
import Foundation
import HapticsClient
import LibraryClient
import MyTagsClient
@testable import SettingFeature
import Sharing
import Testing
import TestingSupport

extension SiteProfileCopyTests {
    static let memberID = "1234567"
    static let passHash = "0123456789abcdef0123456789abcdef"

    static let sourceFields: [SiteProfileFormField] = [
        SiteProfileFormField(name: "uh", value: "0"),
        SiteProfileFormField(name: "vp", value: ""),
        SiteProfileFormField(name: "xn_9", value: "on"),
        SiteProfileFormField(name: "apply", value: "Apply")
    ]

    @MainActor
    @Test
    func exhentaiSyncFallsBackToEhentaiMemberIDBeforeHostMirrorCompletes() async {
        let cookieClient = CookieClient.testing()
        cookieClient.setOrEditCookie(
            for: GalleryHost.ehentai.url, key: Defaults.Cookie.ipbMemberId, value: Self.memberID
        )
        cookieClient.setOrEditCookie(
            for: GalleryHost.ehentai.url, key: Defaults.Cookie.ipbPassHash, value: Self.passHash
        )
        let (submitGate, releaseSubmit) = AsyncStream<Void>.makeStream()

        let sourceSnapshot = Self.snapshot(
            profiles: [EhProfile(value: 1, name: "Default", isSelected: true)],
            fields: Self.sourceFields
        )
        let createdSetting = Self.setting(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 2, name: "EhPanda", isSelected: true)
            ]
        )
        let echoSnapshot = Self.snapshot(profiles: createdSetting.ehProfiles, fields: Self.sourceFields)

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { host in
            #expect(host == .exhentai)
            return sourceSnapshot
        }
        ehSettingClient.performProfileAction = { host, action, name, set in
            #expect(host == .exhentai)
            #expect(action == .create)
            #expect(name == "EhPanda")
            #expect(set == nil)
            return createdSetting
        }
        ehSettingClient.submitRawChanges = { host, fields in
            #expect(host == .exhentai)
            #expect(fields == Self.sourceFields)
            for await _ in submitGate { break }
            return echoSnapshot
        }

        let store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: ehSettingClient)
        store.state.$setting.withLock({ $0.galleryHost = .exhentai })

        let expectedPending = PendingSiteProfileCopy(
            memberID: Self.memberID, sourceProfileValue: 1, fields: Self.sourceFields
        )
        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await store.receive(\.fetchEhProfileIndexDone) {
            $0.$siteProfileCopy.withLock({ $0.setPending(expectedPending, for: .exhentai) })
        }
        await store.receive(\.createDefaultEhProfile)
        await store.receive(\.createDefaultEhProfileDone)
        await store.receive(\.applyCopiedEhProfileSettings)
        releaseSubmit.finish()
        await store.receive(\.applyCopiedEhProfileSettingsDone) {
            $0.isSyncingEhProfile = false
            $0.$siteProfileCopy.withLock({ $0.clearPending(for: .exhentai) })
        }
        await store.finish()

        #expect(
            cookieClient.getCookie(GalleryHost.exhentai.url, Defaults.Cookie.selectedProfile).rawValue == "2"
        )
        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
    }

    @MainActor
    @Test
    func singleProfileWithNonEmptyFieldsAndEmptyMemberIDAbortsWithoutCreate() async {
        let cookieClient = CookieClient.testing()
        let sourceSnapshot = Self.snapshot(
            profiles: [EhProfile(value: 1, name: "Default", isSelected: true)],
            fields: Self.sourceFields
        )

        var state = SettingReducer.State(usesMacWindowRouting: false)
        state.$setting.withLock({ $0.galleryHost = .ehentai })
        state.isSyncingEhProfile = true
        let store = TestStore(initialState: state, reducer: SettingReducer.init) {
            $0.analyticsClient = .noop; $0.applicationClient = .noop
            $0.cookieClient = cookieClient; $0.dfClient = .noop
            $0.ehSettingClient = .unimplemented; $0.fileClient = .noop
            $0.hapticsClient = .noop; $0.libraryClient = .noop; $0.myTagsClient = .noop
        }
        await store.send(
            .fetchEhProfileIndexDone(host: .ehentai, memberID: "", result: .success(sourceSnapshot))
        ) {
            $0.isSyncingEhProfile = false
        }
        await store.finish()

        #expect(store.state.isSyncingEhProfile == false)
        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
    }

    @MainActor
    @Test
    func signedOutLaunchesAndFailedLoginTriggerZeroProfileCalls() async throws {
        let cookieClient = CookieClient.testing()
        let store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: .unimplemented)
        store.exhaustivity = .off

        await store.send(.loadUserSettings)
        await store.send(.fetchEhProfileIndex)
        await store.send(.pushLogin)
        let loginID = try #require(store.state.path.ids.last)
        await store.send(.path(.element(id: loginID, action: .login(.loginDone(.failure(.networkingFailed))))))
        await store.send(.path(.element(id: loginID, action: .login(.loginDone(.success(nil))))))
        await store.finish()

        #expect(store.state.isSyncingEhProfile == false)
        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
    }

    @MainActor
    static func assertExistingEhPandaProfileNoOp(name: String, value: Int) async {
        let cookieClient = signedInCookieClient()
        let snapshot = snapshot(
            profiles: [EhProfile(value: value, name: name, isSelected: true)],
            fields: sourceFields
        )
        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { _ in snapshot }

        let store = makeStore(cookieClient: cookieClient, ehSettingClient: ehSettingClient)
        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await store.receive(\.fetchEhProfileIndexDone) {
            $0.isSyncingEhProfile = false
        }
        await store.finish()

        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
        #expect(
            cookieClient.getCookie(GalleryHost.ehentai.url, Defaults.Cookie.selectedProfile).rawValue == String(value)
        )
    }

    @MainActor
    static func assertApplyFailurePreservesPending(
        snapshot: SiteProfileSnapshot,
        configureClient: (inout EhSettingClient) -> Void
    ) async {
        let cookieClient = signedInCookieClient()
        let pending = defaultPending()

        @Shared(.siteProfileCopy) var sharedCopy
        $sharedCopy.withLock({ $0.setPending(pending, for: .ehentai) })

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { _ in snapshot }
        configureClient(&ehSettingClient)

        let store = makeStore(cookieClient: cookieClient, ehSettingClient: ehSettingClient)
        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await store.receive(\.fetchEhProfileIndexDone)
        await store.receive(\.applyCopiedEhProfileSettings)
        await store.receive(\.applyCopiedEhProfileSettingsDone) {
            $0.isSyncingEhProfile = false
        }
        await store.finish()

        #expect(store.state.siteProfileCopy.pending(for: .ehentai) == pending)
    }

    @MainActor
    static func assertStalePendingClearsWithoutSubmit(
        stalePending: PendingSiteProfileCopy,
        snapshot: SiteProfileSnapshot,
        expectedSelectedValue: String
    ) async {
        let cookieClient = signedInCookieClient()

        @Shared(.siteProfileCopy) var sharedCopy
        $sharedCopy.withLock({ $0.setPending(stalePending, for: .ehentai) })

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { _ in snapshot }

        let store = makeStore(cookieClient: cookieClient, ehSettingClient: ehSettingClient)
        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await store.receive(\.fetchEhProfileIndexDone) {
            $0.$siteProfileCopy.withLock({ $0.clearPending(for: .ehentai) })
            $0.isSyncingEhProfile = false
        }
        await store.finish()

        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
        #expect(
            cookieClient.getCookie(GalleryHost.ehentai.url, Defaults.Cookie.selectedProfile).rawValue
                == expectedSelectedValue
        )
    }

    static func defaultPending() -> PendingSiteProfileCopy {
        PendingSiteProfileCopy(memberID: memberID, sourceProfileValue: 1, fields: sourceFields)
    }

    static func signedInCookieClient() -> CookieClient {
        CookieClient.testing(memberID: memberID, passHash: passHash)
    }

    static func snapshot(profiles: [EhProfile], fields: [SiteProfileFormField]) -> SiteProfileSnapshot {
        SiteProfileSnapshot(ehSetting: setting(profiles: profiles), formFields: fields)
    }

    static func setting(profiles: [EhProfile], isCapableOfCreatingNewProfile: Bool = true) -> EhSetting {
        guard !isCapableOfCreatingNewProfile else { return .empty(ehProfiles: profiles) }
        return EhSetting(
            ehProfiles: profiles, isCapableOfCreatingNewProfile: false,
            capableLoadThroughHathSetting: .anyClient, capableImageResolution: .auto,
            capableSearchResultCount: .fifty, capableThumbnailConfigRowCount: .forty,
            capableThumbnailConfigSizes: [], loadThroughHathSetting: .anyClient, hahRegion: .autoDetect,
            imageResolution: .auto, imageSizeWidth: 0, imageSizeHeight: 0, galleryName: .default,
            archiverBehavior: .autoSelectOriginalAutoStart, displayMode: .compact,
            searchRangeIndicatorStyle: .normal, enableGalleryThumbnailSelector: false,
            disabledCategories: Array(repeating: false, count: 10),
            favoriteCategories: Array(repeating: "", count: 10), favoritesSortOrder: .favoritedTime,
            ratingsColor: "", tagFilteringThreshold: 0, tagWatchingThreshold: 0, showFilteredRemovalCount: true,
            excludedLanguages: Array(repeating: false, count: 50), excludedUploaders: "",
            searchResultCount: .fifty, thumbnailLoadTiming: .onPageLoad, thumbnailConfigSize: .normal,
            thumbnailConfigRows: .ten, coverScaleFactor: 0, viewportVirtualWidth: 0,
            commentsSortOrder: .recent, commentVotesShowTiming: .always,
            tagsSortOrder: .alphabetical, galleryPageNumbering: .none
        )
    }

    @MainActor
    static func makeStore(
        cookieClient: CookieClient,
        ehSettingClient: EhSettingClient,
        opensAccount: Bool = false
    ) -> TestStoreOf<SettingReducer> {
        var state = SettingReducer.State(usesMacWindowRouting: false)
        state.$setting.withLock({ $0.galleryHost = .ehentai })
        if opensAccount {
            state.path.append(.account(.init()))
        }
        return TestStore(initialState: state, reducer: SettingReducer.init) {
            $0.analyticsClient = .noop; $0.applicationClient = .noop
            $0.cookieClient = cookieClient; $0.dfClient = .noop
            $0.ehSettingClient = ehSettingClient; $0.fileClient = .noop
            $0.hapticsClient = .noop; $0.libraryClient = .noop; $0.myTagsClient = .noop
        }
    }
}
