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

@Suite(.isolatedAppStorage)
struct SiteProfileCopyTests {
    private static let memberID = "1234567"
    private static let passHash = "0123456789abcdef0123456789abcdef"

    private static let sourceFields: [SiteProfileFormField] = [
        SiteProfileFormField(name: "uh", value: "0"),
        SiteProfileFormField(name: "vp", value: ""),
        SiteProfileFormField(name: "xn_9", value: "on"),
        SiteProfileFormField(name: "apply", value: "Apply")
    ]

    @MainActor
    @Test
    func singleProfileAutoSelectedCreateCopiesRawFieldsAndClearsPending() async throws {
        let cookieClient = Self.signedInCookieClient()
        let pendingBeforeCreate = LockIsolated<PendingSiteProfileCopy?>(nil)
        let cookieBeforeSubmit = LockIsolated<String?>(nil)
        let submittedFields = LockIsolated<[SiteProfileFormField]>([])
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
        ehSettingClient.fetchProfileSnapshot = { _ in sourceSnapshot }
        ehSettingClient.performProfileAction = { _, action, name, set in
            #expect(action == .create)
            #expect(name == "EhPanda")
            #expect(set == nil)
            let persisted = Shared(.siteProfileCopy)
            pendingBeforeCreate.setValue(persisted.wrappedValue.pending(for: .ehentai))
            return createdSetting
        }
        ehSettingClient.submitRawChanges = { _, fields in
            cookieBeforeSubmit.setValue(
                cookieClient.getCookie(GalleryHost.ehentai.url, Defaults.Cookie.selectedProfile).rawValue
            )
            submittedFields.setValue(fields)
            for await _ in submitGate { break }
            return echoSnapshot
        }

        let store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: ehSettingClient)
        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await store.receive(\.fetchEhProfileIndexDone) {
            $0.$siteProfileCopy.withLock({ $0.setPending(Self.defaultPending(), for: .ehentai) })
        }
        await store.receive(\.createDefaultEhProfile)
        await store.receive(\.createDefaultEhProfileDone)
        await store.receive(\.applyCopiedEhProfileSettings)
        releaseSubmit.finish()
        await store.receive(\.applyCopiedEhProfileSettingsDone) {
            $0.isSyncingEhProfile = false
            $0.$siteProfileCopy.withLock({ $0.clearPending(for: .ehentai) })
        }
        await store.finish()

        let capturedPending = try #require(pendingBeforeCreate.value)
        #expect(capturedPending == Self.defaultPending())
        #expect(cookieBeforeSubmit.value == "2")
        #expect(submittedFields.value == Self.sourceFields)
        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
    }

    @MainActor
    @Test
    func singleProfileExplicitSelectWritesCookieBeforeProfileSetAndSubmit() async {
        let cookieClient = Self.signedInCookieClient()
        let steps = LockIsolated<[String]>([])
        let (submitGate, releaseSubmit) = AsyncStream<Void>.makeStream()

        let sourceSnapshot = Self.snapshot(
            profiles: [EhProfile(value: 1, name: "Default", isSelected: true)],
            fields: Self.sourceFields
        )
        let createdSetting = Self.setting(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: true),
                EhProfile(value: 2, name: "EhPanda", isSelected: false)
            ]
        )
        let switchedSetting = Self.setting(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 2, name: "EhPanda", isSelected: true)
            ]
        )
        let echoSnapshot = Self.snapshot(profiles: switchedSetting.ehProfiles, fields: Self.sourceFields)

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { _ in
            steps.withValue({ $0.append("fetch") })
            return sourceSnapshot
        }
        ehSettingClient.performProfileAction = { _, action, name, set in
            if action == .create {
                #expect(name == "EhPanda")
                steps.withValue({ $0.append("create") })
                return createdSetting
            }
            #expect(action == nil)
            #expect(name == nil)
            #expect(set == 2)
            let spCookie = cookieClient.getCookie(
                GalleryHost.ehentai.url, Defaults.Cookie.selectedProfile
            ).rawValue
            steps.withValue({ $0.append("cookie:\(spCookie)") })
            steps.withValue({ $0.append("profileSet:2") })
            return switchedSetting
        }
        ehSettingClient.submitRawChanges = { _, fields in
            #expect(fields == Self.sourceFields)
            steps.withValue({ $0.append("submit") })
            for await _ in submitGate { break }
            return echoSnapshot
        }

        let store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: ehSettingClient)
        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await store.receive(\.fetchEhProfileIndexDone) {
            $0.$siteProfileCopy.withLock({ $0.setPending(Self.defaultPending(), for: .ehentai) })
        }
        await store.receive(\.createDefaultEhProfile)
        await store.receive(\.createDefaultEhProfileDone)
        await store.receive(\.applyCopiedEhProfileSettings)
        releaseSubmit.finish()
        await store.receive(\.applyCopiedEhProfileSettingsDone) {
            $0.isSyncingEhProfile = false
            $0.$siteProfileCopy.withLock({ $0.clearPending(for: .ehentai) })
        }
        await store.finish()

        #expect(steps.value == ["fetch", "create", "cookie:2", "profileSet:2", "submit"])
        #expect(
            cookieClient.getCookie(GalleryHost.ehentai.url, Defaults.Cookie.selectedProfile).rawValue == "2"
        )
    }

    @MainActor
    @Test
    func multiProfileCreatesEhPandaAndSetsCookieWithoutCopyingSettings() async {
        let cookieClient = Self.signedInCookieClient()
        let createCount = LockIsolated(0)

        let sourceSnapshot = Self.snapshot(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: true),
                EhProfile(value: 2, name: "Reader", isSelected: false)
            ],
            fields: Self.sourceFields
        )
        let createdSetting = Self.setting(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 2, name: "Reader", isSelected: false),
                EhProfile(value: 3, name: "EhPanda", isSelected: true)
            ]
        )

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { _ in sourceSnapshot }
        ehSettingClient.performProfileAction = { _, action, name, _ in
            #expect(action == .create)
            #expect(name == "EhPanda")
            createCount.withValue({ $0 += 1 })
            return createdSetting
        }

        let store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: ehSettingClient)
        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await store.receive(\.fetchEhProfileIndexDone)
        await store.receive(\.createDefaultEhProfile)
        await store.receive(\.createDefaultEhProfileDone) {
            $0.isSyncingEhProfile = false
        }
        await store.finish()

        #expect(createCount.value == 1)
        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
        #expect(
            cookieClient.getCookie(GalleryHost.ehentai.url, Defaults.Cookie.selectedProfile).rawValue == "3"
        )
    }

    @MainActor
    @Test
    func singleExistingEhPandaProfileWritesCookieWithoutCreateOrCopy() async {
        await Self.assertExistingEhPandaProfileNoOp(name: "EhPanda", value: 2)
    }

    @MainActor
    @Test
    func singleExistingEhPandaDefaultProfileWritesCookieWithoutCreateOrCopy() async {
        await Self.assertExistingEhPandaProfileNoOp(name: "EhPanda (Default)", value: 1)
    }

    @MainActor
    @Test
    func incapableAccountStopsWithoutCreateOrPendingCopy() async {
        let cookieClient = Self.signedInCookieClient()
        let snapshot = SiteProfileSnapshot(
            ehSetting: Self.setting(
                profiles: [EhProfile(value: 1, name: "Default", isSelected: true)],
                isCapableOfCreatingNewProfile: false
            ),
            formFields: Self.sourceFields
        )
        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { _ in snapshot }

        let store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: ehSettingClient)
        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await store.receive(\.fetchEhProfileIndexDone) {
            $0.isSyncingEhProfile = false
        }
        await store.finish()

        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
    }

    @MainActor
    @Test
    func lostCreateResponseRetriesSelectAndSubmitOnLaterLaunchWithoutDuplicateCreate() async {
        let cookieClient = Self.signedInCookieClient()
        let expectedPending = Self.defaultPending()

        let launch1Source = Self.snapshot(
            profiles: [EhProfile(value: 1, name: "Default", isSelected: true)],
            fields: Self.sourceFields
        )
        var launch1Client = EhSettingClient.unimplemented
        launch1Client.fetchProfileSnapshot = { _ in launch1Source }
        launch1Client.performProfileAction = { (_, _, _, _) async throws(AppError) -> EhSetting in
            throw .networkingFailed
        }

        let launch1Store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: launch1Client)
        await launch1Store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await launch1Store.receive(\.fetchEhProfileIndexDone) {
            $0.$siteProfileCopy.withLock({ $0.setPending(expectedPending, for: .ehentai) })
        }
        await launch1Store.receive(\.createDefaultEhProfile)
        await launch1Store.receive(\.createDefaultEhProfileDone) {
            $0.isSyncingEhProfile = false
        }
        await launch1Store.finish()

        #expect(launch1Store.state.siteProfileCopy.pending(for: .ehentai) == expectedPending)

        let steps = LockIsolated<[String]>([])
        let (submitGate, releaseSubmit) = AsyncStream<Void>.makeStream()
        let launch2Snapshot = Self.snapshot(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: true),
                EhProfile(value: 2, name: "EhPanda", isSelected: false)
            ],
            fields: [SiteProfileFormField(name: "vp", value: "0")]
        )
        let switchedSetting = Self.setting(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 2, name: "EhPanda", isSelected: true)
            ]
        )
        let echoSnapshot = Self.snapshot(profiles: switchedSetting.ehProfiles, fields: Self.sourceFields)

        var launch2Client = EhSettingClient.unimplemented
        launch2Client.fetchProfileSnapshot = { _ in
            steps.withValue({ $0.append("fetch") })
            return launch2Snapshot
        }
        launch2Client.performProfileAction = { _, action, name, set in
            #expect(action == nil)
            #expect(name == nil)
            #expect(set == 2)
            let spCookie = cookieClient.getCookie(
                GalleryHost.ehentai.url, Defaults.Cookie.selectedProfile
            ).rawValue
            steps.withValue({ $0.append("cookie:\(spCookie)") })
            steps.withValue({ $0.append("profileSet:2") })
            return switchedSetting
        }
        launch2Client.submitRawChanges = { _, fields in
            #expect(fields == Self.sourceFields)
            steps.withValue({ $0.append("submit") })
            for await _ in submitGate { break }
            return echoSnapshot
        }

        let launch2Store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: launch2Client)
        #expect(launch2Store.state.siteProfileCopy.pending(for: .ehentai) == expectedPending)

        await launch2Store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await launch2Store.receive(\.fetchEhProfileIndexDone)
        await launch2Store.receive(\.applyCopiedEhProfileSettings)
        releaseSubmit.finish()
        await launch2Store.receive(\.applyCopiedEhProfileSettingsDone) {
            $0.isSyncingEhProfile = false
            $0.$siteProfileCopy.withLock({ $0.clearPending(for: .ehentai) })
        }
        await launch2Store.finish()

        #expect(steps.value == ["fetch", "cookie:2", "profileSet:2", "submit"])
        #expect(launch2Store.state.siteProfileCopy == SiteProfileCopyState())
    }

    @MainActor
    @Test
    func submitFailurePreservesPendingCopyAndRetriesOnLaterLaunch() async {
        let cookieClient = Self.signedInCookieClient()
        let pending = Self.defaultPending()
        let twoProfileSnapshot = Self.snapshot(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 2, name: "EhPanda", isSelected: true)
            ],
            fields: Self.sourceFields
        )

        @Shared(.siteProfileCopy) var sharedCopy
        $sharedCopy.withLock({ $0.setPending(pending, for: .ehentai) })

        var failClient = EhSettingClient.unimplemented
        failClient.fetchProfileSnapshot = { _ in twoProfileSnapshot }
        failClient.submitRawChanges = { (_, _) async throws(AppError) -> SiteProfileSnapshot in
            throw .networkingFailed
        }

        let launch1Store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: failClient)
        await launch1Store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await launch1Store.receive(\.fetchEhProfileIndexDone)
        await launch1Store.receive(\.applyCopiedEhProfileSettings)
        await launch1Store.receive(\.applyCopiedEhProfileSettingsDone) {
            $0.isSyncingEhProfile = false
        }
        await launch1Store.finish()

        #expect(launch1Store.state.siteProfileCopy.pending(for: .ehentai) == pending)

        let (submitGate, releaseSubmit) = AsyncStream<Void>.makeStream()
        var retryClient = EhSettingClient.unimplemented
        retryClient.fetchProfileSnapshot = { _ in twoProfileSnapshot }
        retryClient.submitRawChanges = { _, fields in
            #expect(fields == Self.sourceFields)
            for await _ in submitGate { break }
            return twoProfileSnapshot
        }

        let launch2Store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: retryClient)
        await launch2Store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await launch2Store.receive(\.fetchEhProfileIndexDone)
        await launch2Store.receive(\.applyCopiedEhProfileSettings)
        releaseSubmit.finish()
        await launch2Store.receive(\.applyCopiedEhProfileSettingsDone) {
            $0.isSyncingEhProfile = false
            $0.$siteProfileCopy.withLock({ $0.clearPending(for: .ehentai) })
        }
        await launch2Store.finish()

        #expect(launch2Store.state.siteProfileCopy == SiteProfileCopyState())
    }

    @MainActor
    @Test
    func submitUnselectedEchoPreservesPendingCopy() async {
        let snapshot = Self.snapshot(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 2, name: "EhPanda", isSelected: true)
            ],
            fields: Self.sourceFields
        )
        let wrongEcho = Self.snapshot(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: true),
                EhProfile(value: 2, name: "EhPanda", isSelected: false)
            ],
            fields: Self.sourceFields
        )
        await Self.assertApplyFailurePreservesPending(snapshot: snapshot) { client in
            client.submitRawChanges = { _, _ in wrongEcho }
        }
    }

    @MainActor
    @Test
    func submitMismatchedFieldsEchoPreservesPendingCopy() async {
        let snapshot = Self.snapshot(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 2, name: "EhPanda", isSelected: true)
            ],
            fields: Self.sourceFields
        )
        let mismatchedEcho = Self.snapshot(
            profiles: snapshot.ehProfiles,
            fields: [
                SiteProfileFormField(name: "uh", value: "0"),
                SiteProfileFormField(name: "vp", value: "0"),
                SiteProfileFormField(name: "xn_9", value: "on"),
                SiteProfileFormField(name: "apply", value: "Apply")
            ]
        )
        await Self.assertApplyFailurePreservesPending(snapshot: snapshot) { client in
            client.submitRawChanges = { _, _ in mismatchedEcho }
        }
    }

    @MainActor
    @Test
    func createResponseOmittingEhPandaProfileAbortsWithoutSubmitAndPreservesPending() async {
        let cookieClient = Self.signedInCookieClient()
        let expectedPending = Self.defaultPending()
        let sourceSnapshot = Self.snapshot(
            profiles: [EhProfile(value: 1, name: "Default", isSelected: true)],
            fields: Self.sourceFields
        )
        let missingTargetSetting = Self.setting(
            profiles: [EhProfile(value: 1, name: "Default", isSelected: true)]
        )

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { _ in sourceSnapshot }
        ehSettingClient.performProfileAction = { _, _, _, _ in missingTargetSetting }

        let store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: ehSettingClient)
        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await store.receive(\.fetchEhProfileIndexDone) {
            $0.$siteProfileCopy.withLock({ $0.setPending(expectedPending, for: .ehentai) })
        }
        await store.receive(\.createDefaultEhProfile)
        await store.receive(\.createDefaultEhProfileDone) {
            $0.isSyncingEhProfile = false
        }
        await store.finish()

        #expect(store.state.siteProfileCopy.pending(for: .ehentai) == expectedPending)
    }

    @MainActor
    @Test
    func profileSetFailureAbortsWithoutSubmitAndPreservesPending() async {
        let snapshot = Self.snapshot(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: true),
                EhProfile(value: 2, name: "EhPanda", isSelected: false)
            ],
            fields: Self.sourceFields
        )
        await Self.assertApplyFailurePreservesPending(snapshot: snapshot) { client in
            client.performProfileAction = { (_, _, _, _) async throws(AppError) -> EhSetting in
                throw .networkingFailed
            }
        }
    }

    @MainActor
    @Test
    func profileSetUnselectedResponseAbortsWithoutSubmitAndPreservesPending() async {
        let snapshot = Self.snapshot(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: true),
                EhProfile(value: 2, name: "EhPanda", isSelected: false)
            ],
            fields: Self.sourceFields
        )
        let stillUnselected = Self.setting(profiles: snapshot.ehProfiles)
        await Self.assertApplyFailurePreservesPending(snapshot: snapshot) { client in
            client.performProfileAction = { _, _, _, _ in stillUnselected }
        }
    }

    @MainActor
    @Test
    func concurrentFetchWhileSyncingIsIgnored() async {
        let cookieClient = Self.signedInCookieClient()
        let fetchCount = LockIsolated(0)
        let (enteredStream, enteredContinuation) = AsyncStream<Void>.makeStream()
        let (releaseStream, releaseContinuation) = AsyncStream<Void>.makeStream()
        let (submitGate, releaseSubmit) = AsyncStream<Void>.makeStream()

        let snapshot = Self.snapshot(
            profiles: [EhProfile(value: 2, name: "EhPanda", isSelected: true)],
            fields: Self.sourceFields
        )

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { _ in
            fetchCount.withValue({ $0 += 1 })
            enteredContinuation.yield(())
            for await _ in releaseStream { break }
            return snapshot
        }

        let store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: ehSettingClient)
        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        for await _ in enteredStream { break }

        await store.send(.fetchEhProfileIndex)
        #expect(fetchCount.value == 1)

        releaseContinuation.yield(())
        releaseContinuation.finish()
        await store.receive(\.fetchEhProfileIndexDone) {
            $0.isSyncingEhProfile = false
        }
        await store.finish()

        #expect(fetchCount.value == 1)
    }

    @MainActor
    @Test
    func fetchFailurePreservesPendingCopyAndResetsInFlightFlagForRetry() async {
        let cookieClient = Self.signedInCookieClient()
        let pending = Self.defaultPending()
        let twoProfileSnapshot = Self.snapshot(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 2, name: "EhPanda", isSelected: true)
            ],
            fields: Self.sourceFields
        )
        let attempt = LockIsolated(0)
        let (submitGate, releaseSubmit) = AsyncStream<Void>.makeStream()

        @Shared(.siteProfileCopy) var sharedCopy
        $sharedCopy.withLock({ $0.setPending(pending, for: .ehentai) })

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { (_: GalleryHost) async throws(AppError) -> SiteProfileSnapshot in
            let current = attempt.withValue { value in
                value += 1
                return value
            }
            if current == 1 {
                throw .networkingFailed
            }
            return twoProfileSnapshot
        }
        ehSettingClient.submitRawChanges = { _, _ in
            for await _ in submitGate { break }
            return twoProfileSnapshot
        }

        let store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: ehSettingClient)
        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await store.receive(\.fetchEhProfileIndexDone) {
            $0.isSyncingEhProfile = false
        }
        #expect(store.state.siteProfileCopy.pending(for: .ehentai) == pending)

        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await store.receive(\.fetchEhProfileIndexDone)
        await store.receive(\.applyCopiedEhProfileSettings)
        releaseSubmit.finish()
        await store.receive(\.applyCopiedEhProfileSettingsDone) {
            $0.isSyncingEhProfile = false
            $0.$siteProfileCopy.withLock({ $0.clearPending(for: .ehentai) })
        }
        await store.finish()
    }

    @MainActor
    @Test
    func logoutMidSyncCancelsEffectClearsStateAndAllowsRelogin() async throws {
        let cookieClient = Self.signedInCookieClient()
        let pending = Self.defaultPending()
        let (enteredStream, enteredContinuation) = AsyncStream<Void>.makeStream()
        let (releaseStream, releaseContinuation) = AsyncStream<Void>.makeStream()
        let (submitGate, releaseSubmit) = AsyncStream<Void>.makeStream()
        let attempt = LockIsolated(0)
        let postReloginSnapshot = Self.snapshot(
            profiles: [EhProfile(value: 2, name: "EhPanda", isSelected: true)],
            fields: Self.sourceFields
        )

        @Shared(.siteProfileCopy) var sharedCopy
        $sharedCopy.withLock({ $0.setPending(pending, for: .ehentai) })

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { _ in
            let current = attempt.withValue { value in
                value += 1
                return value
            }
            if current == 1 {
                enteredContinuation.yield(())
                for await _ in releaseStream {
                    break
                }
            }
            return postReloginSnapshot
        }

        let store = Self.makeStore(
            cookieClient: cookieClient,
            ehSettingClient: ehSettingClient,
            opensAccount: true
        )
        let accountID = try #require(store.state.path.ids.first)

        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        for await _ in enteredStream { break }

        await store.send(.path(.element(id: accountID, action: .account(.onLogoutConfirmButtonTapped)))) {
            $0.$siteProfileCopy.withLock({ $0 = SiteProfileCopyState() })
            $0.isSyncingEhProfile = false
        }
        releaseContinuation.finish()

        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
        #expect(store.state.isSyncingEhProfile == false)

        cookieClient.setOrEditCookie(
            for: GalleryHost.ehentai.url, key: Defaults.Cookie.ipbMemberId, value: Self.memberID
        )
        cookieClient.setOrEditCookie(
            for: GalleryHost.ehentai.url, key: Defaults.Cookie.ipbPassHash, value: Self.passHash
        )

        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await store.receive(\.fetchEhProfileIndexDone) {
            $0.isSyncingEhProfile = false
        }
        await store.finish()
    }

    @MainActor
    @Test
    func stalePendingWithMismatchingMemberIDClearsWithoutSubmit() async {
        let stalePending = PendingSiteProfileCopy(
            memberID: "other-member", sourceProfileValue: 1, fields: Self.sourceFields
        )
        let snapshot = Self.snapshot(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 2, name: "EhPanda", isSelected: true)
            ],
            fields: Self.sourceFields
        )
        await Self.assertStalePendingClearsWithoutSubmit(
            stalePending: stalePending, snapshot: snapshot, expectedSelectedValue: "2"
        )
    }

    @MainActor
    @Test
    func stalePendingWithMoreThanTwoProfilesClearsWithoutSubmit() async {
        let snapshot = Self.snapshot(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 2, name: "Reader", isSelected: false),
                EhProfile(value: 3, name: "EhPanda", isSelected: true)
            ],
            fields: Self.sourceFields
        )
        await Self.assertStalePendingClearsWithoutSubmit(
            stalePending: Self.defaultPending(), snapshot: snapshot, expectedSelectedValue: "3"
        )
    }

    @MainActor
    @Test
    func stalePendingWithMissingOrMatchingSourceValueClearsWithoutSubmit() async {
        let stalePending = PendingSiteProfileCopy(
            memberID: Self.memberID, sourceProfileValue: 2, fields: Self.sourceFields
        )
        let snapshot = Self.snapshot(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 2, name: "EhPanda", isSelected: true)
            ],
            fields: Self.sourceFields
        )
        await Self.assertStalePendingClearsWithoutSubmit(
            stalePending: stalePending, snapshot: snapshot, expectedSelectedValue: "2"
        )
    }

    @MainActor
    @Test
    func emptyProfilesSnapshotClearsStalePendingAndIssuesNoCreate() async {
        let cookieClient = Self.signedInCookieClient()
        let snapshot = Self.snapshot(profiles: [], fields: Self.sourceFields)

        @Shared(.siteProfileCopy) var sharedCopy
        $sharedCopy.withLock({ $0.setPending(Self.defaultPending(), for: .ehentai) })

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { _ in snapshot }

        let store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: ehSettingClient)
        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        await store.receive(\.fetchEhProfileIndexDone) {
            $0.$siteProfileCopy.withLock({ $0.clearPending(for: .ehentai) })
            $0.isSyncingEhProfile = false
        }
        await store.finish()

        #expect(store.state.siteProfileCopy == SiteProfileCopyState())
    }

    @MainActor
    @Test
    func originatingHostIsPreservedAcrossHostFlipDuringSync() async {
        let cookieClient = Self.signedInCookieClient()
        let recordedHosts = LockIsolated<[GalleryHost]>([])
        let (enteredStream, enteredContinuation) = AsyncStream<Void>.makeStream()
        let (releaseStream, releaseContinuation) = AsyncStream<Void>.makeStream()
        let (submitGate, releaseSubmit) = AsyncStream<Void>.makeStream()

        let sourceSnapshot = Self.snapshot(
            profiles: [EhProfile(value: 1, name: "Default", isSelected: true)],
            fields: Self.sourceFields
        )
        let createdSetting = Self.setting(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: true),
                EhProfile(value: 2, name: "EhPanda", isSelected: false)
            ]
        )
        let switchedSetting = Self.setting(
            profiles: [
                EhProfile(value: 1, name: "Default", isSelected: false),
                EhProfile(value: 2, name: "EhPanda", isSelected: true)
            ]
        )
        let echoSnapshot = Self.snapshot(profiles: switchedSetting.ehProfiles, fields: Self.sourceFields)

        var ehSettingClient = EhSettingClient.unimplemented
        ehSettingClient.fetchProfileSnapshot = { host in
            recordedHosts.withValue({ $0.append(host) })
            enteredContinuation.yield(())
            for await _ in releaseStream { break }
            return sourceSnapshot
        }
        ehSettingClient.performProfileAction = { host, action, _, _ in
            recordedHosts.withValue({ $0.append(host) })
            return action == .create ? createdSetting : switchedSetting
        }
        ehSettingClient.submitRawChanges = { host, _ in
            recordedHosts.withValue({ $0.append(host) })
            for await _ in submitGate { break }
            return echoSnapshot
        }

        let store = Self.makeStore(cookieClient: cookieClient, ehSettingClient: ehSettingClient)
        await store.send(.fetchEhProfileIndex) {
            $0.isSyncingEhProfile = true
        }
        for await _ in enteredStream { break }

        store.state.$setting.withLock({ $0.galleryHost = .exhentai })
        releaseContinuation.yield(())
        releaseContinuation.finish()

        await store.receive(\.fetchEhProfileIndexDone) {
            $0.$siteProfileCopy.withLock({ $0.setPending(Self.defaultPending(), for: .ehentai) })
        }
        await store.receive(\.createDefaultEhProfile)
        await store.receive(\.createDefaultEhProfileDone)
        await store.receive(\.applyCopiedEhProfileSettings)
        releaseSubmit.finish()
        await store.receive(\.applyCopiedEhProfileSettingsDone) {
            $0.isSyncingEhProfile = false
            $0.$siteProfileCopy.withLock({ $0.clearPending(for: .ehentai) })
        }
        await store.finish()

        #expect(recordedHosts.value == [.ehentai, .ehentai, .ehentai, .ehentai])
        #expect(
            cookieClient.getCookie(GalleryHost.ehentai.url, Defaults.Cookie.selectedProfile).rawValue == "2"
        )
        #expect(
            cookieClient.getCookie(GalleryHost.exhentai.url, Defaults.Cookie.selectedProfile).rawValue.isEmpty
        )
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
    private static func assertExistingEhPandaProfileNoOp(name: String, value: Int) async {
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
    private static func assertApplyFailurePreservesPending(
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
    private static func assertStalePendingClearsWithoutSubmit(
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

    private static func defaultPending() -> PendingSiteProfileCopy {
        PendingSiteProfileCopy(memberID: memberID, sourceProfileValue: 1, fields: sourceFields)
    }

    private static func signedInCookieClient() -> CookieClient {
        CookieClient.testing(memberID: memberID, passHash: passHash)
    }

    private static func snapshot(profiles: [EhProfile], fields: [SiteProfileFormField]) -> SiteProfileSnapshot {
        SiteProfileSnapshot(ehSetting: setting(profiles: profiles), formFields: fields)
    }

    private static func setting(profiles: [EhProfile], isCapableOfCreatingNewProfile: Bool = true) -> EhSetting {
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
    private static func makeStore(
        cookieClient: CookieClient,
        ehSettingClient: EhSettingClient,
        opensAccount: Bool = false
    ) -> TestStoreOf<SettingReducer> {
        var state = SettingReducer.State()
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
