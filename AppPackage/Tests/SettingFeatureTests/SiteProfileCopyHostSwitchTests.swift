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
import ImageLimitClient
import ImageLimitFeature
import LibraryClient
import MyTagsClient
@testable import SettingFeature
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct SiteProfileCopyHostSwitchTests {
    @MainActor
    @Test
    func hostSwitchFromEhentaiToExhentaiCopiesSingleProfileWithoutAffectingEhentai() async throws {
        let cookieClient = SiteProfileCopyTests.signedInCookieClient()
        cookieClient.setOrEditCookie(
            for: GalleryHost.ehentai.url, key: Defaults.Cookie.selectedProfile, value: "7"
        )
        let ehentaiPending = SiteProfileCopyTests.defaultPending()
        @Shared(.siteProfileCopy) var sharedCopy
        $sharedCopy.withLock({ $0.setPending(ehentaiPending, for: .ehentai) })

        let (fetchGate, releaseFetch) = AsyncStream<Void>.makeStream()
        let (submitGate, releaseSubmit) = AsyncStream<Void>.makeStream()
        let sourceSnapshot = SiteProfileCopyTests.snapshot(
            profiles: [EhProfile(value: 1, name: "Default", isSelected: true)],
            fields: SiteProfileCopyTests.sourceFields
        )
        let createdSetting = SiteProfileCopyTests.setting(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 2, name: "EhPanda", isSelected: true)
            ]
        )
        let echoSnapshot = SiteProfileCopyTests.snapshot(
            profiles: createdSetting.ehProfiles,
            fields: SiteProfileCopyTests.sourceFields
        )

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { host in
            #expect(host == .exhentai)
            for await _ in fetchGate { break }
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
            #expect(fields == SiteProfileCopyTests.sourceFields)
            for await _ in submitGate { break }
            return echoSnapshot
        }

        let myTagsHosts = LockIsolated<[GalleryHost]>([])
        let (myTagsGate, releaseMyTags) = AsyncStream<Void>.makeStream()
        let store = Self.makeStore(
            cookieClient: cookieClient,
            ehSettingClient: ehSettingClient,
            myTagsClient: Self.gatedMyTagsClient(gate: myTagsGate, recordedHosts: myTagsHosts)
        )
        let accountID = try #require(store.state.path.ids.first)
        let expectedExhentaiPending = PendingSiteProfileCopy(
            memberID: SiteProfileCopyTests.memberID,
            sourceProfileValue: 1,
            fields: SiteProfileCopyTests.sourceFields
        )

        await Self.switchToExhentaiAndStartSync(
            store: store,
            accountID: accountID,
            releaseMyTags: releaseMyTags
        )
        releaseFetch.finish()
        await store.receive(\.fetchEhProfileIndexDone) {
            $0.$siteProfileCopy.withLock({ $0.setPending(expectedExhentaiPending, for: .exhentai) })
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

        #expect(myTagsHosts.value == [.exhentai])
        #expect(
            cookieClient.getCookie(GalleryHost.exhentai.url, Defaults.Cookie.selectedProfile).rawValue == "2"
        )
        #expect(
            cookieClient.getCookie(GalleryHost.ehentai.url, Defaults.Cookie.selectedProfile).rawValue == "7"
        )
        #expect(store.state.siteProfileCopy.pending(for: .ehentai) == ehentaiPending)
        #expect(store.state.siteProfileCopy.pending(for: .exhentai) == nil)
    }

    @MainActor
    @Test
    func hostSwitchWhileSignedOutTriggersNoProfileFetch() async throws {
        let cookieClient = CookieClient.testing()
        let store = Self.makeStore(
            cookieClient: cookieClient,
            ehSettingClient: .unimplemented,
            myTagsClient: .noop
        )
        let accountID = try #require(store.state.path.ids.first)

        await store.send(.path(.element(id: accountID, action: .account(.galleryHostChanged(.exhentai))))) {
            $0.$setting.withLock({ $0.galleryHost = .exhentai })
        }
        await store.receive(\.path[id: accountID].account.delegate)
        await store.receive(\.fetchMyTags)
        await store.receive(\.fetchEhProfileIndex)
        await store.finish()

        #expect(store.state.isSyncingEhProfile == false)
        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
    }

    @MainActor
    @Test
    func hostSwitchWithExistingEhPandaPerformsNoCreateOrCopy() async throws {
        let cookieClient = SiteProfileCopyTests.signedInCookieClient()
        let (fetchGate, releaseFetch) = AsyncStream<Void>.makeStream()
        let snapshot = SiteProfileCopyTests.snapshot(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 4, name: "EhPanda", isSelected: true)
            ],
            fields: SiteProfileCopyTests.sourceFields
        )

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { host in
            #expect(host == .exhentai)
            for await _ in fetchGate { break }
            return snapshot
        }

        let myTagsHosts = LockIsolated<[GalleryHost]>([])
        let (myTagsGate, releaseMyTags) = AsyncStream<Void>.makeStream()
        let store = Self.makeStore(
            cookieClient: cookieClient,
            ehSettingClient: ehSettingClient,
            myTagsClient: Self.gatedMyTagsClient(gate: myTagsGate, recordedHosts: myTagsHosts)
        )
        let accountID = try #require(store.state.path.ids.first)

        await Self.switchToExhentaiAndStartSync(
            store: store,
            accountID: accountID,
            releaseMyTags: releaseMyTags
        )
        releaseFetch.finish()
        await store.receive(\.fetchEhProfileIndexDone) {
            $0.isSyncingEhProfile = false
        }
        await store.finish()

        #expect(myTagsHosts.value == [.exhentai])
        #expect(
            cookieClient.getCookie(GalleryHost.exhentai.url, Defaults.Cookie.selectedProfile).rawValue == "4"
        )
        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
    }

    @MainActor
    @Test
    func hostSwitchWithMultipleProfilesCreatesWithoutCopy() async throws {
        let cookieClient = SiteProfileCopyTests.signedInCookieClient()
        let (fetchGate, releaseFetch) = AsyncStream<Void>.makeStream()
        let createCount = LockIsolated(0)
        let snapshot = SiteProfileCopyTests.snapshot(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: true),
                EhProfile(value: 2, name: "Reader", isSelected: false)
            ],
            fields: SiteProfileCopyTests.sourceFields
        )
        let createdSetting = SiteProfileCopyTests.setting(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 2, name: "Reader", isSelected: false),
                EhProfile(value: 3, name: "EhPanda", isSelected: true)
            ]
        )

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { host in
            #expect(host == .exhentai)
            for await _ in fetchGate { break }
            return snapshot
        }
        ehSettingClient.performProfileAction = { host, action, name, _ in
            #expect(host == .exhentai)
            #expect(action == .create)
            #expect(name == "EhPanda")
            createCount.withValue({ $0 += 1 })
            return createdSetting
        }

        let myTagsHosts = LockIsolated<[GalleryHost]>([])
        let (myTagsGate, releaseMyTags) = AsyncStream<Void>.makeStream()
        let store = Self.makeStore(
            cookieClient: cookieClient,
            ehSettingClient: ehSettingClient,
            myTagsClient: Self.gatedMyTagsClient(gate: myTagsGate, recordedHosts: myTagsHosts)
        )
        let accountID = try #require(store.state.path.ids.first)

        await Self.switchToExhentaiAndStartSync(
            store: store,
            accountID: accountID,
            releaseMyTags: releaseMyTags
        )
        releaseFetch.finish()
        await store.receive(\.fetchEhProfileIndexDone)
        await store.receive(\.createDefaultEhProfile)
        await store.receive(\.createDefaultEhProfileDone) {
            $0.isSyncingEhProfile = false
        }
        await store.finish()

        #expect(createCount.value == 1)
        #expect(myTagsHosts.value == [.exhentai])
        #expect(
            cookieClient.getCookie(GalleryHost.exhentai.url, Defaults.Cookie.selectedProfile).rawValue == "3"
        )
        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
    }

    @MainActor
    @Test
    func hostSwitchMidSyncCancelsPreviousHostAndSyncsNewHost() async throws {
        let cookieClient = SiteProfileCopyTests.signedInCookieClient()
        let recordedHosts = LockIsolated<[GalleryHost]>([])
        let (ehentaiEntered, ehentaiEnteredContinuation) = AsyncStream<Void>.makeStream()
        let (ehentaiGate, releaseEhentai) = AsyncStream<Void>.makeStream()
        let (exhentaiGate, releaseExhentai) = AsyncStream<Void>.makeStream()

        let ehentaiSnapshot = SiteProfileCopyTests.snapshot(
            profiles: [EhProfile(value: 1, name: "Default", isSelected: true)],
            fields: SiteProfileCopyTests.sourceFields
        )
        let exhentaiSnapshot = SiteProfileCopyTests.snapshot(
            profiles: [EhProfile(value: 5, name: "EhPanda", isSelected: true)],
            fields: SiteProfileCopyTests.sourceFields
        )

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { host in
            recordedHosts.withValue({ $0.append(host) })
            if host == .ehentai {
                ehentaiEnteredContinuation.yield(())
                for await _ in ehentaiGate { break }
                return ehentaiSnapshot
            }
            for await _ in exhentaiGate { break }
            return exhentaiSnapshot
        }

        let myTagsHosts = LockIsolated<[GalleryHost]>([])
        let (myTagsGate, releaseMyTags) = AsyncStream<Void>.makeStream()
        let store = Self.makeStore(
            cookieClient: cookieClient,
            ehSettingClient: ehSettingClient,
            myTagsClient: Self.gatedMyTagsClient(gate: myTagsGate, recordedHosts: myTagsHosts)
        )
        let accountID = try #require(store.state.path.ids.first)

        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        for await _ in ehentaiEntered { break }

        await Self.switchToExhentaiAndStartSync(
            store: store,
            accountID: accountID,
            wasSyncingBeforeSwitch: true,
            releaseMyTags: releaseMyTags
        )
        releaseExhentai.finish()
        await store.receive(\.fetchEhProfileIndexDone) {
            $0.isSyncingEhProfile = false
        }
        releaseEhentai.finish()
        await store.finish()

        #expect(recordedHosts.value == [.ehentai, .exhentai])
        #expect(myTagsHosts.value == [.exhentai])
        #expect(
            cookieClient.getCookie(GalleryHost.exhentai.url, Defaults.Cookie.selectedProfile).rawValue == "5"
        )
        #expect(
            cookieClient.getCookie(GalleryHost.ehentai.url, Defaults.Cookie.selectedProfile).rawValue.isEmpty
        )
        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
    }

    @MainActor
    private static func switchToExhentaiAndStartSync(
        store: TestStoreOf<SettingReducer>,
        accountID: StackElementID,
        wasSyncingBeforeSwitch: Bool = false,
        releaseMyTags: AsyncStream<Void>.Continuation
    ) async {
        await store.send(.path(.element(id: accountID, action: .account(.galleryHostChanged(.exhentai))))) {
            $0.$setting.withLock({ $0.galleryHost = .exhentai })
        }
        if wasSyncingBeforeSwitch {
            await store.receive(\.path[id: accountID].account.delegate) {
                $0.isSyncingEhProfile = false
            }
        } else {
            await store.receive(\.path[id: accountID].account.delegate)
        }
        await store.receive(\.path[id: accountID].account.imageLimit.refresh) {
            $0.path[id: accountID, case: \.account]?.imageLimit.activeHost = .exhentai
            $0.path[id: accountID, case: \.account]?.imageLimit.loadState = .loading
        }
        await store.receive(\.fetchMyTags)
        await store.receive(\.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        let noopStatus = ImageLimitStatus(
            mode: .unlimited,
            balances: ImageLimitBalances(galleryPoints: 0, credits: 0)
        )
        await store.receive(\.path[id: accountID].account.imageLimit.fetchStatusDone.success) {
            $0.path[id: accountID, case: \.account]?.imageLimit.loadState = .loaded(noopStatus)
        }
        await store.receive(\.path[id: accountID].account.imageLimit.delegate.statusLoaded)
        releaseMyTags.finish()
        await store.receive(\.fetchMyTagsDone) {
            $0.$user.withLock({ $0.myTags = MyTags(tagSets: []) })
        }
    }

    private static func gatedMyTagsClient(
        gate: AsyncStream<Void>,
        recordedHosts: LockIsolated<[GalleryHost]>
    ) -> MyTagsClient {
        var client = MyTagsClient.noop
        client.fetchMyTags = { host in
            recordedHosts.withValue({ $0.append(host) })
            for await _ in gate { break }
            return MyTagsResponse(myTags: MyTags(tagSets: []), apiuid: 0, apikey: "")
        }
        return client
    }

    @MainActor
    private static func makeStore(
        cookieClient: CookieClient,
        ehSettingClient: EhSettingClient,
        myTagsClient: MyTagsClient
    ) -> TestStoreOf<SettingReducer> {
        var state = SettingReducer.State()
        state.$setting.withLock({ $0.galleryHost = .ehentai })
        state.path.append(.account(.init()))
        return TestStore(initialState: state, reducer: SettingReducer.init) {
            $0.analyticsClient = .noop
            $0.applicationClient = .noop
            $0.cookieClient = cookieClient
            $0.dfClient = .noop
            $0.ehSettingClient = ehSettingClient
            $0.fileClient = .noop
            $0.hapticsClient = .noop
            $0.imageLimitClient = .noop
            $0.libraryClient = .noop
            $0.myTagsClient = myTagsClient
        }
    }
}
