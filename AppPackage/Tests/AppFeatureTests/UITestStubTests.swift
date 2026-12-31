import AirFeedback
@testable import AppFeature
import AppModels
import ClipboardClient
import ComposableArchitecture
import CustomDump
import DownloadClient
import FeedbackFeature
import Foundation
import Sharing
import SwiftUI
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct UITestStubTests {
    @MainActor
    @Test
    func hostedStoreKeepsItsFixturesWhenTheCallingTestScopeChanges() async {
        @Dependency(\.defaultAppStorage) var appStorage
        let store = Store(
            initialState: AppReducer.State(), reducer: AppReducer.init,
            withDependencies: {
                UITestAutomation.configureVisualTestHost(&$0, firstLaunch: .answered, appStorage: appStorage)
            }
        )

        await withDependencies {
            // A host scene transition can arrive while an unrelated test's dependencies are current.
            // Calling this test value would report the same unimplemented endpoint as the regression.
            $0.downloadClient = DownloadClientKey.testValue
        } operation: {
            await store.send(.onScenePhaseChange(.background)).finish()
        }

        // The host is preset past the age wall, so the phase report reached the store's client.
        #expect(store.isUnlocked)
        #expect(store.recordedScenePhase == nil)
        #expect(store.scenePhase == .background)
        #expect(store.hasEnteredBackground)
    }

    // MARK: First-launch preset

    @Test(arguments: [
        ["EHPANDA_UITEST_STUB_NETWORK": "1"],
        ["EHPANDA_VISUAL_TEST_HOST": "1"],
        ["EHPANDA_UITEST_STUB_NETWORK": "1", "EHPANDA_UITEST_FIRST_LAUNCH": "Analytics"],
        ["EHPANDA_UITEST_STUB_NETWORK": "1", "EHPANDA_UITEST_FIRST_LAUNCH": "nope"],
        ["EHPANDA_UITEST_STUB_NETWORK": "1", "EHPANDA_UITEST_FIRST_LAUNCH": ""]
    ])
    func anAutomatedLaunchIsPresetPastTheFirstLaunch(environment: [String: String]) throws {
        let configuration = try #require(
            try UITestAutomation.resolve(environment: environment, now: .now, isTesting: true)
        )
        #expect(configuration.firstLaunchPreset == .answered)
    }

    @Test(arguments: ["show", " show\n"])
    func showAsksForTheRealFirstLaunch(value: String) throws {
        let configuration = try #require(
            try UITestAutomation.resolve(
                environment: ["EHPANDA_UITEST_STUB_NETWORK": "1", "EHPANDA_UITEST_FIRST_LAUNCH": value],
                now: .now
            )
        )
        #expect(configuration.firstLaunchPreset == .cleared)
    }

    @Test(arguments: ["analytics", " analytics\n"])
    func analyticsOpensTheLaunchOnTheAnalyticsChoice(value: String) throws {
        let configuration = try #require(
            try UITestAutomation.resolve(
                environment: ["EHPANDA_UITEST_STUB_NETWORK": "1", "EHPANDA_UITEST_FIRST_LAUNCH": value],
                now: .now
            )
        )
        #expect(configuration.firstLaunchPreset == .ageConfirmed)
    }

    // A launch that only overrides a client runs the real app on the user's data, answers included.
    @Test(arguments: [
        ["EHPANDA_UITEST_CLIPBOARD_URL": "https://e-hentai.org/g/1/token/"],
        ["EHPANDA_UITEST_FORCE_PAUSE_REFUSAL": "notFound"],
        ["EHPANDA_UITEST_CLIPBOARD_URL": "https://e-hentai.org/g/1/token/", "EHPANDA_UITEST_FIRST_LAUNCH": "show"]
    ])
    func aClientOverrideAloneGetsNoPreset(environment: [String: String]) throws {
        let configuration = try #require(try UITestAutomation.resolve(environment: environment, now: .now))
        #expect(configuration.firstLaunchPreset == nil)
    }

    @Test(arguments: [[:], ["EHPANDA_UITEST_FIRST_LAUNCH": "show"]])
    func noAutomationKeyMeansNoPreset(environment: [String: String]) throws {
        #expect(try UITestAutomation.resolve(environment: environment, now: .now) == nil)
        #expect(UITestAutomation.firstLaunchPreset(environment: environment, isAutomatedLaunch: false) == nil)
    }

    @Test
    func aCaptureLaunchIsPreset() {
        #expect(UITestAutomation.firstLaunchPreset(environment: [:], isAutomatedLaunch: true) == .answered)
        #expect(
            UITestAutomation.firstLaunchPreset(
                environment: ["EHPANDA_UITEST_FIRST_LAUNCH": "show"], isAutomatedLaunch: true
            ) == .cleared
        )
    }

    @Test
    func thePresetWritesBothAnswersAndShowClearsThem() {
        @Shared(.setting) var setting
        UITestAutomation.applyFirstLaunchPreset(.answered)
        #expect(setting.ageDeclarationVersion == AgeDeclaration.currentVersion)
        #expect(setting.analyticsLevel == .minimal)

        UITestAutomation.applyFirstLaunchPreset(.cleared)
        #expect(setting.ageDeclarationVersion == nil)
        #expect(setting.analyticsLevel == nil)

        $setting.withLock({ $0.analyticsLevel = .full })
        UITestAutomation.applyFirstLaunchPreset(.ageConfirmed)
        #expect(setting.ageDeclarationVersion == AgeDeclaration.currentVersion)
        #expect(setting.analyticsLevel == nil)

        $setting.withLock({ $0.analyticsLevel = .full })
        UITestAutomation.applyFirstLaunchPreset(nil)
        #expect(setting.analyticsLevel == .full)
    }

    // MARK: Stubbed-launch storage, request log and reader keys

    @Test(arguments: [
        BlockListCase(
            value: #"[{"memberID":"1","name":"A"},{"memberID":"2","name":"B"}]"#,
            expected: [.init(memberID: "1", name: "A"), .init(memberID: "2", name: "B")]
        ),
        BlockListCase(value: nil, expected: []),
        BlockListCase(value: "not json", expected: []),
        BlockListCase(value: #"{"A": "B"}"#, expected: []),
        // The name-keyed list from before the member ID (owner decision) is malformed now.
        BlockListCase(value: #"["A","B"]"#, expected: []),
        BlockListCase(value: #"[{"memberID":"1","name":"A"},{"name":"B"}]"#, expected: []),
        BlockListCase(
            value: #"[{"memberID":"1","name":"A"},{"memberID":"","name":"B"},{"memberID":"1","name":"C"}]"#,
            expected: [.init(memberID: "1", name: "A")]
        )
    ])
    func everyStubbedLaunchStartsFromTheBlockListItNames(_ blockList: BlockListCase) throws {
        var environment = ["EHPANDA_UITEST_STUB_NETWORK": "1"]
        environment["EHPANDA_UITEST_BLOCKED_USERS"] = blockList.value
        let configuration = try #require(try UITestAutomation.resolve(environment: environment, now: .now))
        expectNoDifference(configuration.storagePreset?.blockedCommentUsers, blockList.expected)
    }

    @Test
    func theDisplayNameKeyNamesTheSignedInUser() throws {
        let named = try #require(
            try UITestAutomation.resolve(
                environment: ["EHPANDA_UITEST_STUB_NETWORK": "1", "EHPANDA_UITEST_DISPLAY_NAME": " X "],
                now: .now
            )
        )
        #expect(named.storagePreset?.displayName == "X")

        let unnamed = try #require(
            try UITestAutomation.resolve(environment: ["EHPANDA_UITEST_STUB_NETWORK": "1"], now: .now)
        )
        #expect(unnamed.storagePreset == UITestAutomation.StoragePreset(blockedCommentUsers: [], displayName: nil))
    }

    @Test
    func theStoragePresetReplacesTheBlockListAndTheDisplayName() {
        @Shared(.blockedCommentUsers) var blockedUsers
        @Shared(.user) var user
        $blockedUsers.withLock({ $0 = [.init(memberID: "9", name: "Earlier")] })
        $user.withLock({ $0.displayName = "Earlier" })

        let preset: [BlockedCommentUser] = [.init(memberID: "1", name: "A"), .init(memberID: "2", name: "B")]
        UITestAutomation.StoragePreset(blockedCommentUsers: preset, displayName: "X").apply()
        expectNoDifference(blockedUsers, preset)
        expectNoDifference(user.displayName, "X")

        UITestAutomation.StoragePreset(blockedCommentUsers: [], displayName: nil).apply()
        expectNoDifference(blockedUsers, [])
        expectNoDifference(user.displayName, nil)
    }

    @Test
    func theFilterRulesKeySeedsCanonicalRules() throws {
        let value = #"[{"kind":"uploader","value":"JnTo"},{"kind":"tag","value":"f:catgirl"}]"#
        let configuration = try #require(
            try UITestAutomation.resolve(
                environment: ["EHPANDA_UITEST_STUB_NETWORK": "1", "EHPANDA_UITEST_FILTER_RULES": value],
                now: .now
            )
        )
        let rules = try #require(configuration.storagePreset?.filterRules.rules)

        #expect(rules.map(\.kind) == [.uploader, .tag])
        #expect(rules.map(\.value) == ["JnTo", "female:catgirl"])
    }

    @Test(arguments: [
        #"[{"kind":"comment","value":"x"},{"kind":"tag","value":"catgirl"},{"kind":"uploader","value":"A"}]"#,
        #"[{"kind":"uploader","value":"A"},{"kind":"uploader","value":"a"}]"#
    ])
    func theFilterRulesKeyDropsInvalidAndDuplicateEntries(value: String) throws {
        let configuration = try #require(
            try UITestAutomation.resolve(
                environment: ["EHPANDA_UITEST_STUB_NETWORK": "1", "EHPANDA_UITEST_FILTER_RULES": value],
                now: .now
            )
        )

        #expect(configuration.storagePreset?.filterRules.rules.map(\.value) == ["A"])
    }

    @Test(arguments: [nil, "not json", #"{"kind":"uploader","value":"A"}"#] as [String?])
    func aMissingOrMalformedFilterRulesKeySeedsNoRules(value: String?) throws {
        var environment = ["EHPANDA_UITEST_STUB_NETWORK": "1"]
        environment["EHPANDA_UITEST_FILTER_RULES"] = value
        let configuration = try #require(try UITestAutomation.resolve(environment: environment, now: .now))

        #expect(configuration.storagePreset?.filterRules == SiteFilterRules())
    }

    @Test
    func theStoragePresetReplacesTheStoredFilterRules() throws {
        @Shared(.siteFilterRules) var siteFilterRules
        let earlier = try #require(SiteFilterRule(kind: .titleKeyword, value: "Earlier"))
        $siteFilterRules.withLock({ $0 = SiteFilterRules(rules: [earlier]) })

        let seeded = try #require(SiteFilterRule(kind: .uploader, value: "JnTo"))
        UITestAutomation.StoragePreset(blockedCommentUsers: [], displayName: nil, filterRules: [seeded]).apply()
        expectNoDifference(siteFilterRules.rules, [seeded])

        UITestAutomation.StoragePreset(blockedCommentUsers: [], displayName: nil).apply()
        expectNoDifference(siteFilterRules, SiteFilterRules())
    }

    @Test
    func theStoragePresetClearsTheRememberedLibraryPickerChoice() {
        @Shared(.libraryPickerChoice) var pickerChoice
        $pickerChoice.withLock({ $0 = LibraryPickerChoice(group: .downloads(.folder("Reading"))) })

        UITestAutomation.StoragePreset(blockedCommentUsers: [], displayName: nil).apply()
        expectNoDifference(pickerChoice, nil)
    }

    struct MatchScreenOrientationCase: Sendable {
        let value: String?
        let expected: Bool
    }

    @Test(arguments: [
        MatchScreenOrientationCase(value: "0", expected: false),
        MatchScreenOrientationCase(value: " 0 ", expected: false),
        MatchScreenOrientationCase(value: "1", expected: true),
        MatchScreenOrientationCase(value: nil, expected: true),
        MatchScreenOrientationCase(value: "", expected: true),
        MatchScreenOrientationCase(value: "off", expected: true)
    ])
    func theMatchScreenOrientationKeyStartsTheLaunchOffOnlyForZero(_ launch: MatchScreenOrientationCase) throws {
        var environment = ["EHPANDA_UITEST_STUB_NETWORK": "1"]
        environment["EHPANDA_UITEST_MATCH_SCREEN_ORIENTATION"] = launch.value
        let configuration = try #require(try UITestAutomation.resolve(environment: environment, now: .now))
        #expect(configuration.storagePreset?.matchesScreenOrientation == launch.expected)
    }

    @Test
    func theStoragePresetWritesOnlyWhetherTheReaderMatchesTheScreenOrientation() {
        @Shared(.setting) var setting
        let stored = ReadingOrientationPreferences(
            isEnabled: true, landscapeDirection: .leftToRight, portraitDirection: .rightToLeft
        )
        $setting.withLock({ $0.readingOrientation = stored })

        let off = UITestAutomation.StoragePreset(
            blockedCommentUsers: [], displayName: nil, matchesScreenOrientation: false
        )
        off.apply()
        var expected = stored
        expected.isEnabled = false
        expectNoDifference(setting.readingOrientation, expected)

        // An earlier launch's off is undone by a launch that does not ask for it.
        UITestAutomation.StoragePreset(blockedCommentUsers: [], displayName: nil).apply()
        expectNoDifference(setting.readingOrientation, stored)
    }

    @Test
    func theRequestLogKeyNamesTheFile() throws {
        let configuration = try #require(
            try UITestAutomation.resolve(
                environment: [
                    "EHPANDA_UITEST_STUB_NETWORK": "1",
                    "EHPANDA_UITEST_REQUEST_LOG": " /tmp/EhPanda UI Test/requests.log "
                ],
                now: .now
            )
        )
        expectNoDifference(
            configuration.requestLogURL?.path(percentEncoded: false),
            "/tmp/EhPanda UI Test/requests.log"
        )
    }

    @Test
    func aRequestThroughTheStubAppendsOneLine() async throws {
        let log = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).log")
        // The log is process-wide, so a parallel test's requests can land in it too; this test's own requests go
        // to a host no other test uses, and only its lines are counted.
        let host = "request-log-\(UUID().uuidString.lowercased()).invalid"
        UITestStubURLProtocol.configure(requestLog: log)
        defer {
            UITestStubURLProtocol.configure(requestLog: nil)
            do {
                try FileManager.default.removeItem(at: log)
            } catch {
                Issue.record(error)
            }
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [UITestStubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }

        _ = try await session.data(from: try #require(URL(string: "https://\(host)/g/1/token/?p=2")))
        var request = URLRequest(url: try #require(URL(string: "https://\(host)/api.php")))
        request.httpMethod = "POST"
        request.httpBody = Data("{}".utf8)
        _ = try await session.data(for: request)

        let lines = try String(contentsOf: log, encoding: .utf8)
            .split(separator: "\n")
            .filter({ $0.contains(host) })
        expectNoDifference(lines, ["GET \(host) /g/1/token/", "POST \(host) /api.php"])
    }

    @Test(arguments: LaunchFlagCase.all)
    func dropInitialIdleAsksTheReaderToDropItsFirstIdleReport(_ dropIdle: LaunchFlagCase) throws {
        var environment = ["EHPANDA_UITEST_STUB_NETWORK": "1"]
        environment["EHPANDA_UITEST_DROP_INITIAL_IDLE"] = dropIdle.value
        let configuration = try #require(try UITestAutomation.resolve(environment: environment, now: .now))
        #expect(configuration.dropsReaderInitialIdleReport == dropIdle.expected)
    }

    /// Only a launch that asks for them is served the reader's pages: every other stubbed reader keeps the failure
    /// placeholders the reader UI tests read the screen by.
    @Test(arguments: LaunchFlagCase.all)
    func readerPagesAsksTheStubToServeTheReadersPages(_ readerPages: LaunchFlagCase) throws {
        var environment = ["EHPANDA_UITEST_STUB_NETWORK": "1"]
        environment["EHPANDA_UITEST_READER_PAGES"] = readerPages.value
        let configuration = try #require(try UITestAutomation.resolve(environment: environment, now: .now))
        #expect(configuration.servesReaderPages == readerPages.expected)
    }

    /// The multi-page viewer is the reader's only way to a page's key, so it alone decides whether pages load: it
    /// is answered in a launch that serves the reader's pages, and is a page without a fixture in any other.
    @Test
    func theMultiPageViewerIsAnsweredOnlyWhereTheReadersPagesAreServed() throws {
        let viewer = try #require(URL(string: "https://e-hentai.org/mpv/3103480/0000000000/"))
        let gallery = try #require(URL(string: "https://e-hentai.org/g/3103480/0000000000/"))

        #expect(UITestStubURLProtocol.answersMultiPageViewer(at: viewer, servesReaderPages: true))
        #expect(!UITestStubURLProtocol.answersMultiPageViewer(at: viewer, servesReaderPages: false))
        #expect(!UITestStubURLProtocol.answersMultiPageViewer(at: gallery, servesReaderPages: true))
        #expect(UITestStubURLProtocol.fixtureName(for: viewer) == nil)
    }

    /// The keys change only a stubbed launch: alone they opt nothing in, and beside a key that overrides a client
    /// only, the real app runs on the user's data with nothing written and nothing logged.
    @Test
    func thePhaseLaunchKeysNeedAStubbedLaunch() throws {
        let keys = [
            "EHPANDA_UITEST_FIRST_LAUNCH": "analytics",
            "EHPANDA_UITEST_REQUEST_LOG": "/tmp/requests.log",
            "EHPANDA_UITEST_BLOCKED_USERS": #"[{"memberID":"1","name":"A"}]"#,
            "EHPANDA_UITEST_DISPLAY_NAME": "X",
            "EHPANDA_UITEST_MATCH_SCREEN_ORIENTATION": "0",
            "EHPANDA_UITEST_DROP_INITIAL_IDLE": "1",
            "EHPANDA_UITEST_REPORT_SCENARIO": "failSend",
            "EHPANDA_UITEST_READER_PAGES": "1"
        ]
        #expect(try UITestAutomation.resolve(environment: keys, now: .now) == nil)

        let clientOnly = try #require(
            try UITestAutomation.resolve(
                environment: keys.merging(["EHPANDA_UITEST_FORCE_PAUSE_REFUSAL": "notFound"], uniquingKeysWith: { $1 }),
                now: .now
            )
        )
        #expect(clientOnly.firstLaunchPreset == nil)
        #expect(clientOnly.storagePreset == nil)
        #expect(clientOnly.requestLogURL == nil)
        #expect(!clientOnly.dropsReaderInitialIdleReport)
        #expect(clientOnly.reportScenario == .ready)
        #expect(!clientOnly.servesReaderPages)
    }

    /// A hosted visual test renders into storage of its own, made fresh for each store, so its block list is
    /// already empty and no stored name carries over; the storage preset is for the simulator's shared storage.
    @Test
    func aVisualHostWritesNoStoragePreset() throws {
        let configuration = try #require(
            try UITestAutomation.resolve(
                environment: [
                    "EHPANDA_VISUAL_TEST_HOST": "1",
                    "EHPANDA_UITEST_BLOCKED_USERS": #"[{"memberID":"1","name":"A"}]"#,
                    "EHPANDA_UITEST_MATCH_SCREEN_ORIENTATION": "0"
                ],
                now: .now,
                isTesting: true
            )
        )
        #expect(configuration.storagePreset == nil)
    }

    @MainActor
    @Test
    func aVisualHostShownTheFirstLaunchStartsLocked() {
        @Dependency(\.defaultAppStorage) var appStorage
        let store = Store(initialState: AppReducer.State(), reducer: AppReducer.init) {
            UITestAutomation.configureVisualTestHost(&$0, firstLaunch: .cleared, appStorage: appStorage)
        }
        #expect(!store.isUnlocked)
    }

    @Test
    func visualHostOptInForcesOfflineBootstrap() throws {
        let configuration = try #require(
            try UITestAutomation.resolve(
                environment: ["EHPANDA_VISUAL_TEST_HOST": "1"],
                now: Date(timeIntervalSinceReferenceDate: 123)
            )
        )
        #expect(configuration.shouldStubNetwork)
        #expect(configuration.shouldUseVisualTestHost)
    }

    @Test
    func visualHostFlagRequiresAnActualTestProcess() throws {
        let now = Date(timeIntervalSinceReferenceDate: 123)
        #expect(
            try UITestAutomation.resolve(
                environment: ["EHPANDA_VISUAL_TEST_HOST": "1"],
                now: now,
                isTesting: false
            ) == nil
        )
        #expect(
            try UITestAutomation.resolve(
                environment: ["EHPANDA_VISUAL_TEST_HOST": "0"],
                now: now,
                isTesting: true
            ) == nil
        )
    }

    @Test
    func fixtureRoutesStayHermetic() async throws {
        let fixtureDirectory = FileManager.default.temporaryDirectory
            .appending(component: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(
            at: fixtureDirectory,
            withIntermediateDirectories: true
        )
        defer {
            UITestStubURLProtocol.configure(fixtureDirectory: nil)
            do {
                try FileManager.default.removeItem(at: fixtureDirectory)
            } catch {
                Issue.record(error)
            }
        }

        let fixtures = [
            Fixture(name: "GalleryDetail.html", body: "gallery"),
            Fixture(name: "GalleryDetailAlt.html", body: "alternate"),
            Fixture(name: "GallerySinglePage.html", body: "single-page"),
            Fixture(name: "FrontPageList.html", body: "front-page")
        ]
        for fixture in fixtures {
            try Data(fixture.body.utf8)
                .write(to: fixtureDirectory.appending(path: fixture.name))
        }
        try JSONSerialization.data(withJSONObject: Self.savedMetadata)
            .write(to: fixtureDirectory.appending(path: UITestStubURLProtocol.galleryMetadataFixtureName))

        UITestStubURLProtocol.configure(fixtureDirectory: fixtureDirectory)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [UITestStubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }

        let routes = [
            Route(url: "https://e-hentai.org/g/2725078/token/", body: "gallery", statusCode: 200),
            Route(url: "https://e-hentai.org/g/2930572/token/", body: "alternate", statusCode: 200),
            Route(url: "https://e-hentai.org/s/page-token/2725078-4", body: "single-page", statusCode: 200),
            Route(url: "https://e-hentai.org/?f_search=test", body: "front-page", statusCode: 200),
            Route(url: "https://e-hentai.org/toplist.php?tl=15", body: "front-page", statusCode: 200),
            // ExHentai has no toplist page.
            Route(url: "https://exhentai.org/toplist.php?tl=15", body: "", statusCode: 404),
            Route(url: "https://e-hentai.org/api.php", body: "", statusCode: 404)
        ]
        for route in routes {
            let url = try #require(URL(string: route.url))
            let (data, response) = try await session.data(from: url)
            let httpResponse = try #require(response as? HTTPURLResponse)
            let body = try #require(String(data: data, encoding: .utf8))

            expectNoDifference(body, route.body)
            #expect(httpResponse.statusCode == route.statusCode)
        }

        // The configured mode is process-wide, so the `api.php` POST routes share this test's directory
        // rather than racing a parallel test's.
        let gdata = try await post(["method": "gdata", "gidlist": [[1001, "fixture1"]], "namespace": 1], in: session)
        #expect(gdata.statusCode == 200)
        let object = try #require(try JSONSerialization.jsonObject(with: gdata.data) as? [String: Any])
        let entries = try #require(object["gmetadata"] as? [[String: Any]])
        expectNoDifference(entries.map({ $0["title"] as? String }), ["Library Study 01"])

        let rating = try await post(["method": "rategallery", "gid": 1001, "token": "fixture1"], in: session)
        #expect(rating.statusCode == 404)
        #expect(rating.data.isEmpty)
    }

    private static var savedMetadata: [String: Any] {
        ["gmetadata": [
            ["gid": 1001, "token": "fixture1", "title": "Library Study 01", "title_jpn": ""],
            ["gid": 1002, "token": "fixture2", "title": "Library Study 02", "title_jpn": "図書館 02"]
        ]]
    }

    /// The multi-page viewer's page lists one key per page in the form the parser reads, and a numbered page image is
    /// a PNG.
    @Test
    func multiPageViewerAndPageImagesAreWhatTheReaderParses() throws {
        let page = try #require(String(data: UITestStubURLProtocol.multiPageViewerPage(), encoding: .utf8))
        #expect(page.contains("mpvkey = \"stubmpvkey\";\nvar imagelist = [{"))
        #expect(page.contains("{\"n\":\"156.png\",\"k\":\"stubkey156\"}]"))
        #if os(iOS) || os(macOS)
        #expect(UITestStubURLProtocol.pageImage(number: 5).starts(with: [0x89, 0x50, 0x4E, 0x47]))
        #else
        #expect(UITestStubURLProtocol.pageImage(number: 5).isEmpty)
        #endif
    }

    /// List pages enrich their rows through `gdata`, so the stub answers it as the site does: the
    /// saved entry for each matching gid and token, in request order, and the API's error entry for
    /// any other pair. Another `api.php` method still has no fixture.
    @Test
    func galleryMetadataResponseAnswersRequestedPairsInOrder() throws {
        let fixture = try JSONSerialization.data(withJSONObject: Self.savedMetadata)
        let request = try JSONSerialization.data(withJSONObject: [
            "method": "gdata", "namespace": 1,
            "gidlist": [[1002, "fixture2"], [1001, "fixture1"], [1001, "other"], [7, "seven"]]
        ])
        let response = try #require(
            try UITestStubURLProtocol.galleryMetadataResponse(requestBody: request, fixture: fixture)
        )
        let object = try #require(try JSONSerialization.jsonObject(with: response) as? [String: Any])
        let entries = try #require(object["gmetadata"] as? [[String: Any]])
        expectNoDifference(entries.map({ $0["gid"] as? Int }), [1002, 1001, 1001, 7])
        expectNoDifference(entries.map({ $0["title_jpn"] as? String }), ["図書館 02", "", nil, nil])
        expectNoDifference(
            entries.map({ $0["error"] as? String }),
            [nil, nil, "Key missing, or incorrect key provided.", "Key missing, or incorrect key provided."]
        )

        let rating = try JSONSerialization.data(withJSONObject: ["method": "rategallery", "gid": 1001])
        #expect(try UITestStubURLProtocol.galleryMetadataResponse(requestBody: rating, fixture: fixture) == nil)
    }

    /// A comment vote is answered as the site answers it, from the saved page's score: a vote adds to it, the same
    /// direction again withdraws it, the other direction replaces it. A tag vote gets an empty answer, an image
    /// dispatch names a numbered page image, and any other method has none.
    @Test
    func apiAnswerFollowsTheSitesVoteRules() throws {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "UITestStubVotes-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer {
            do {
                try FileManager.default.removeItem(at: directory)
            } catch {
                Issue.record(error)
            }
        }
        try Data("""
        <span id="comment_score_990001" style="opacity:1.0">+10</span>
        """.utf8).write(to: directory.appending(path: "GalleryDetail.html"))

        var commentVotes = [Int: Int]()
        func answer(_ body: Data) throws -> Data? {
            try UITestStubURLProtocol.apiAnswer(
                requestBody: body, fixtureDirectory: directory, commentVotes: &commentVotes
            )
        }
        func vote(_ direction: Int) throws -> [String: Int] {
            let body = try JSONSerialization.data(withJSONObject: [
                "method": "votecomment", "comment_id": 990_001, "comment_vote": direction
            ])
            let data = try #require(try answer(body))
            return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Int])
        }

        expectNoDifference(try vote(1), ["comment_id": 990_001, "comment_score": 11, "comment_vote": 1])
        expectNoDifference(try vote(1), ["comment_id": 990_001, "comment_score": 10, "comment_vote": 0])
        expectNoDifference(try vote(-1), ["comment_id": 990_001, "comment_score": 9, "comment_vote": -1])
        expectNoDifference(try vote(1), ["comment_id": 990_001, "comment_score": 11, "comment_vote": 1])

        let tag = try JSONSerialization.data(withJSONObject: ["method": "taggallery", "tags": "a:b", "vote": 1])
        let tagAnswer = try #require(try answer(tag))
        #expect(String(data: tagAnswer, encoding: .utf8) == "{}")

        let dispatch = try JSONSerialization.data(withJSONObject: ["method": "imagedispatch", "gid": 1, "page": 7])
        let dispatchAnswer = try #require(try answer(dispatch))
        let dispatched = try #require(try JSONSerialization.jsonObject(with: dispatchAnswer) as? [String: String])
        expectNoDifference(dispatched, ["i": "https://fixtures.ehpanda.invalid/page/7.png", "s": "1"])

        let rating = try JSONSerialization.data(withJSONObject: ["method": "rategallery", "gid": 1])
        #expect(try answer(rating) == nil)
    }

    private func post(_ body: [String: Any], in session: URLSession) async throws -> (data: Data, statusCode: Int) {
        let url = try #require(URL(string: "https://e-hentai.org/api.php"))
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: request)
        return (data, try #require(response as? HTTPURLResponse).statusCode)
    }

    @Test
    func environmentResolutionIsOptInAndBuildsClipboardOverride() throws {
        let now = Date(timeIntervalSinceReferenceDate: 123)
        #expect(UITestAutomation.prepare(environment: [:], now: now) == nil)
        #expect(UITestAutomation.shouldDetectClipboardURL(environment: [:]) == false)

        let clipboardURL = try #require(URL(string: "https://e-hentai.org/g/2725078/token/"))
        let fixturePath = "/tmp/EhPanda UI Test Fixtures"
        let environment = [
            "EHPANDA_UITEST_STUB_NETWORK": " 1 ",
            "EHPANDA_UITEST_FIXTURE_DIR": " \(fixturePath) ",
            "EHPANDA_UITEST_CLIPBOARD_URL": " \(clipboardURL.absoluteString) "
        ]
        let configuration = try #require(
            try UITestAutomation.resolve(environment: environment, now: now)
        )
        let clipboardClient = try #require(configuration.clipboardClient)

        #expect(configuration.shouldStubNetwork)
        #expect(UITestAutomation.shouldDetectClipboardURL(environment: environment))
        expectNoDifference(
            configuration.fixtureDirectory?.path(percentEncoded: false),
            fixturePath
        )
        expectNoDifference(clipboardClient.url(), clipboardURL)
        #expect(clipboardClient.changeCount() > 0)
    }

    /// The seam opts the configuration in on its own (DEF-15-08), and trims what it is given.
    ///
    /// It has to opt in alone: the two refusal arms are wanted on a device against the REAL library,
    /// so a run that also stubbed the network would have nothing to pause. Whitespace is trimmed for
    /// the same reason every other key trims it — a value typed into a scheme's environment editor
    /// carries whatever spacing came with it.
    ///
    /// Every case here drives `resolve`, never `prepare`: preparing installs process-global
    /// dependency overrides, which would leak out of the case into every other test in the process.
    @Test
    func pauseRefusalUnknownArmOptsInAlone() throws {
        let configuration = try #require(
            try UITestAutomation.resolve(
                environment: ["EHPANDA_UITEST_FORCE_PAUSE_REFUSAL": " unknown "],
                now: Date(timeIntervalSinceReferenceDate: 123)
            )
        )

        #expect(configuration.pauseRefusal == .unknown)
        #expect(configuration.shouldStubNetwork == false)
        #expect(configuration.clipboardClient == nil)
    }

    /// The other arm, resolved from its exact spelling.
    @Test
    func pauseRefusalNotFoundArmResolves() throws {
        let configuration = try #require(
            try UITestAutomation.resolve(
                environment: ["EHPANDA_UITEST_FORCE_PAUSE_REFUSAL": "notFound"],
                now: Date(timeIntervalSinceReferenceDate: 123)
            )
        )

        #expect(configuration.pauseRefusal == .notFound)
    }

    /// An unrecognised value is not an override, so alone it opts nothing in at all.
    ///
    /// The same disposition an unknown `EHPANDA_AUTOMATION_TAB` gets. Guessing an arm from a typo
    /// would make a device observation report a refusal nobody asked for.
    @Test
    func pauseRefusalRejectsAnUnrecognizedValue() throws {
        #expect(
            try UITestAutomation.resolve(
                environment: ["EHPANDA_UITEST_FORCE_PAUSE_REFUSAL": "nope"],
                now: Date(timeIntervalSinceReferenceDate: 123)
            ) == nil
        )
    }

    /// The other side of that rejection: alongside a key that DOES opt in, an unrecognised value
    /// stays nil rather than falling back to an arm.
    @Test
    func pauseRefusalStaysNilBesideAnotherOptIn() throws {
        let configuration = try #require(
            try UITestAutomation.resolve(
                environment: [
                    "EHPANDA_UITEST_FORCE_PAUSE_REFUSAL": "nope",
                    "EHPANDA_UITEST_STUB_NETWORK": "1"
                ],
                now: Date(timeIntervalSinceReferenceDate: 123)
            )
        )

        #expect(configuration.shouldStubNetwork)
        #expect(configuration.pauseRefusal == nil)
    }

    /// The arm names the error the override throws, which is the whole point of the seam: a device
    /// observation of `.notFound` has to be the refusal `togglePause` itself answers, not a stand-in
    /// that renders the same caption.
    @Test
    func pauseRefusalCarriesTheBoundarysOwnError() {
        #expect(UITestAutomation.PauseRefusal.notFound.error == .notFound)
        #expect(UITestAutomation.PauseRefusal.unknown.error == .unknown)
    }

    /// The toggle of a single row and the pause and resume of a batch are all refused, so a UI test can force either.
    @Test(arguments: [UITestAutomation.PauseRefusal.notFound, .unknown])
    func pauseRefusalRefusesEveryPauseAndResumeEndpoint(_ refusal: UITestAutomation.PauseRefusal) async {
        var client = DownloadClient()
        refusal.install(into: &client)

        await #expect(throws: refusal.error) { try await client.togglePause("1") }
        await #expect(throws: refusal.error) { try await client.pause("1") }
        await #expect(throws: refusal.error) { try await client.resume("1") }
    }
}

// MARK: Report form scenarios (18.1-04)

extension UITestStubTests {
    /// The Report form's requests go to the gallery URL with a `report` query, so they are routed before the
    /// gallery page; each scenario picks the answer, its status and how long it waits.
    @Test(arguments: ReportRouteCase.all)
    func reportQueriesRouteBeforeTheGalleryPage(_ route: ReportRouteCase) throws {
        let url = try #require(URL(string: route.url))
        let fixtureName = UITestStubURLProtocol.fixtureName(for: url, method: route.method, scenario: route.scenario)
        expectNoDifference(fixtureName, route.fixtureName)
        let answer = UITestStubURLProtocol.reportAnswer(for: url, method: route.method, scenario: route.scenario)
        if let statusCode = route.statusCode {
            expectNoDifference(
                answer,
                UITestStubURLProtocol.ReportAnswer(
                    fixtureName: route.fixtureName, statusCode: statusCode, delay: route.delay
                )
            )
        } else {
            #expect(answer == nil)
        }
    }

    @Test
    func theGalleryPageRouteIsUnchanged() throws {
        let url = try #require(URL(string: "https://e-hentai.org/g/3103480/0000000000/"))
        #expect(UITestStubURLProtocol.fixtureName(for: url) == "GalleryDetail.html")
        let alternate = try #require(URL(string: "https://e-hentai.org/g/2930572/daf4b9880d/?p=1"))
        #expect(UITestStubURLProtocol.fixtureName(for: alternate) == "GalleryDetailAlt.html")
    }

    @Test(arguments: [
        ReportScenarioCase(value: "slowLoad", expected: .slowLoad),
        ReportScenarioCase(value: " holdSend\n", expected: .holdSend),
        ReportScenarioCase(value: "failSend", expected: .failSend),
        ReportScenarioCase(value: "unavailable", expected: .unavailable),
        ReportScenarioCase(value: "ready", expected: .ready),
        ReportScenarioCase(value: "gallery", expected: .ready),
        ReportScenarioCase(value: "copyright", expected: .ready),
        ReportScenarioCase(value: nil, expected: .ready)
    ])
    func aStubbedLaunchNamesItsReportScenario(_ scenario: ReportScenarioCase) throws {
        var environment = ["EHPANDA_UITEST_STUB_NETWORK": "1"]
        environment["EHPANDA_UITEST_REPORT_SCENARIO"] = scenario.value
        let configuration = try #require(try UITestAutomation.resolve(environment: environment, now: .now))
        #expect(configuration.reportScenario == scenario.expected)
    }
}

// MARK: Feedback preset (25.1-08)

extension UITestStubTests {
    @Test(arguments: [
        FeedbackKeyCase(value: "sent", answers: [.sent]),
        FeedbackKeyCase(value: " offline , refused,sent\n", answers: [.offline, .refused, .sent]),
        FeedbackKeyCase(value: "hold", answers: [.hold])
    ])
    func theFeedbackKeyHoldsTheAnswersInOrder(_ key: FeedbackKeyCase) throws {
        let environment = ["EHPANDA_UITEST_STUB_NETWORK": "1", "EHPANDA_UITEST_FEEDBACK": key.value]
        let configuration = try #require(try UITestAutomation.resolve(environment: environment, now: .now))
        #expect(configuration.feedback?.answers == key.answers)
    }

    @Test(arguments: [nil, "", "  ", "nope", "sent,nope", "sent,", "Sent"] as [String?])
    func anyOtherFeedbackKeyLeavesFeedbackOff(value: String?) throws {
        var environment = ["EHPANDA_UITEST_STUB_NETWORK": "1"]
        environment["EHPANDA_UITEST_FEEDBACK"] = value
        let configuration = try #require(try UITestAutomation.resolve(environment: environment, now: .now))
        #expect(configuration.feedback == nil)
    }

    @Test
    func theFeedbackKeyAloneOptsNothingIn() throws {
        let environment = ["EHPANDA_UITEST_FEEDBACK": "sent"]
        #expect(try UITestAutomation.resolve(environment: environment, now: .now) == nil)
    }

    @Test
    func theScriptedClientAnswersInOrderAndRepeatsTheLastAnswer() async throws {
        let client = try #require(UITestAutomation.FeedbackPreset(launchValue: "offline,refused,sent")).client
        #expect(client.isAvailable())
        #expect(client.details() == DiagnosticDetails.current())

        var failures: [FeedbackSendFailure?] = []
        for _ in 0..<4 {
            failures.append(await Self.failure(sendingThrough: client))
        }
        expectNoDifference(failures, [.offline, .notDelivered, nil, nil])
    }

    @Test
    func holdNeverAnswers() async throws {
        let client = try #require(UITestAutomation.FeedbackPreset(launchValue: "hold")).client

        let isStillWaiting = await withTaskGroup(of: Bool.self) { group in
            group.addTask {
                _ = await Self.failure(sendingThrough: client)
                return false
            }
            group.addTask {
                do {
                    try await Task.sleep(for: .milliseconds(200))
                    return true
                } catch {
                    return false
                }
            }
            let first = await group.next()
            group.cancelAll()
            return first == true
        }
        #expect(isStillWaiting)
    }

    @Test
    func thePresetHasNothingToSendWith() throws {
        let file = URL(filePath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "Sources/AppFeature/UITestSupport/UITestAutomation.swift")
        let source = try String(contentsOf: file, encoding: .utf8)

        #expect(source.contains("EHPANDA_UITEST_FEEDBACK"))
        let names = ["FeedbackSender", "AirFeedbackAccess", "URLSession", "FeedbackClient.live", "$0.feedbackClient."]
        for name in names {
            #expect(!source.contains(name), "The file of the preset names \(name).")
        }
    }

    private static func failure(sendingThrough client: FeedbackClient) async -> FeedbackSendFailure? {
        do throws(FeedbackSendFailure) {
            try await client.send(FeedbackDraft(topics: [.other], note: "A note", details: nil))
            return nil
        } catch {
            return error
        }
    }
}

struct FeedbackKeyCase: Sendable, CustomTestStringConvertible {
    let value: String
    let answers: [UITestAutomation.FeedbackAnswer]

    var testDescription: String { "\"\(value)\"" }
}

struct ReportScenarioCase: Sendable, CustomTestStringConvertible {
    let value: String?
    let expected: UITestStubURLProtocol.ReportScenario

    var testDescription: String { value.map({ "\"\($0)\"" }) ?? "absent" }
}

struct ReportRouteCase: Sendable, CustomTestStringConvertible {
    let method: String
    let url: String
    let scenario: UITestStubURLProtocol.ReportScenario
    let fixtureName: String?
    /// `nil` when the request is not a report request.
    let statusCode: Int?
    var delay: Duration = .zero

    var testDescription: String { "\(method) \(url) [\(scenario)]" }

    static let form = "https://e-hentai.org/g/3103480/0000000000/?report=other"
    static let child = "https://e-hentai.org/g/3103480/0000000000/?report=child"
    static let gallery = "https://e-hentai.org/g/3103480/0000000000/"

    static let all: [Self] = [
        Self(method: "GET", url: form, scenario: .ready, fixtureName: "ReportOther.html", statusCode: 200),
        Self(
            method: "GET", url: form, scenario: .slowLoad, fixtureName: "ReportOther.html", statusCode: 200,
            delay: .seconds(6)
        ),
        Self(method: "GET", url: form, scenario: .holdSend, fixtureName: "ReportOther.html", statusCode: 200),
        Self(method: "GET", url: form, scenario: .failSend, fixtureName: "ReportOther.html", statusCode: 200),
        Self(method: "GET", url: form, scenario: .unavailable, fixtureName: "ReportUnavailable.html", statusCode: 200),
        Self(method: "POST", url: child, scenario: .ready, fixtureName: "ReportSentStub.html", statusCode: 200),
        Self(method: "POST", url: form, scenario: .slowLoad, fixtureName: "ReportSentStub.html", statusCode: 200),
        Self(
            method: "POST", url: form, scenario: .holdSend, fixtureName: "ReportSentStub.html", statusCode: 200,
            delay: .seconds(10)
        ),
        Self(method: "POST", url: child, scenario: .failSend, fixtureName: nil, statusCode: 503),
        Self(method: "GET", url: gallery, scenario: .ready, fixtureName: "GalleryDetail.html", statusCode: nil),
        Self(method: "GET", url: gallery, scenario: .unavailable, fixtureName: "GalleryDetail.html", statusCode: nil),
        Self(method: "GET", url: gallery, scenario: .slowLoad, fixtureName: "GalleryDetail.html", statusCode: nil)
    ]
}

struct BlockListCase: Sendable, CustomTestStringConvertible {
    let value: String?
    let expected: [BlockedCommentUser]

    var testDescription: String { value ?? "absent" }
}

/// A launch key that is a flag: a value, and whether it turns the flag on.
struct LaunchFlagCase: Sendable, CustomTestStringConvertible {
    static let all = [
        LaunchFlagCase(value: "1", expected: true),
        LaunchFlagCase(value: " 1 ", expected: true),
        LaunchFlagCase(value: "0", expected: false),
        LaunchFlagCase(value: nil, expected: false)
    ]

    let value: String?
    let expected: Bool

    var testDescription: String { value.map({ "\"\($0)\"" }) ?? "absent" }
}

private struct Fixture: Sendable {
    let name: String
    let body: String
}

private struct Route: Sendable {
    let url: String
    let body: String
    let statusCode: Int
}
