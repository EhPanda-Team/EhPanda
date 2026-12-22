@testable import AnalyticsClient
import AppModels
import Testing
import TestingSupport

// One fixture per signal case: the value a reducer emits, beside the exact wire form it must
// produce. A named struct rather than a positional tuple — the table is long, and `.0`/`.1` reads
// would carry no meaning at the assertion site.
struct SignalRenderingFixture: Sendable {
    let signal: AnalyticsSignal
    let rendered: AnalyticsSignal.Rendered
}

@Suite(.isolatedAppStorage)
struct AnalyticsSignalRenderingTests {
    // Distinctive enough that a substring search for it cannot collide with a signal name, a
    // parameter key, a bucket spelling or any other rendering a payload legitimately carries.
    private static let sentinel = "zqxsentinelsignal4718"

    private static func tag(namespace: String, contents: [String]) -> GalleryTag {
        GalleryTag(
            rawNamespace: namespace,
            contents: contents.map({
                GalleryTag.Content(rawNamespace: namespace, text: $0, isVotedUp: false, isVotedDown: false)
            })
        )
    }

    // Every expected name and key is written out as a literal rather than read back from the
    // rendering layer. These are dashboard identifiers: a rename must fail a test that names the
    // column it would orphan, not quietly follow the source it is supposed to be pinning.
    //
    // Every fixture is built from inputs whose content strings are the sentinel, so the same table
    // serves the no-content sweep below without a second set of values to keep in sync.
    // Internal rather than private: `AnalyticsClientGateTests` drives this same list through the
    // live, noop and spy clients, so a single fixture list serves both suites and cannot drift.
    static let fixtures: [SignalRenderingFixture] = [
        SignalRenderingFixture(
            signal: .homeSectionViewed(.frontPage),
            rendered: .signal(name: "Navigation.homeSectionViewed", parameters: ["Navigation.section": "frontpage"])
        ),
        SignalRenderingFixture(
            signal: .tabOpened(.library),
            rendered: .signal(name: "Navigation.tabOpened", parameters: ["Navigation.tab": "library"])
        ),
        // Two tags under `female` and one under a namespace the site does not publish. The counts
        // ship exact per D-16, so this reads `2` and `1` rather than a bucket spelling, and the
        // unrecognized namespace lands on the one anonymous key instead of minting its own.
        SignalRenderingFixture(
            signal: .galleryDetailOpened(
                category: .artistCG,
                tagNamespaces: .init(tags: [
                    tag(namespace: "female", contents: [sentinel, "\(sentinel)-second"]),
                    tag(namespace: sentinel, contents: ["\(sentinel)-unrecognized"])
                ])
            ),
            rendered: .signal(name: "Navigation.galleryDetailOpened", parameters: [
                "Gallery.category": "artistCG",
                "Gallery.tagNamespace.female": "2",
                "Gallery.tagNamespace.unrecognized": "1"
            ])
        ),
        // `female:` plus the sentinel, a space, and the sentinel again — two words, tag syntax
        // recognized, fifty characters. The length ships exact as D-08's original exception.
        SignalRenderingFixture(
            signal: .searchPerformed(
                shape: .init(keyword: "female:\(sentinel) \(sentinel)"),
                resultCount: .sixToTwenty
            ),
            rendered: .signal(name: "Search.performed", parameters: [
                "Search.wordCount": "2-5",
                "Search.usedTagSyntax": "true",
                "Search.keywordLength": "50",
                "Search.resultCount": "6-20"
            ])
        ),
        SignalRenderingFixture(
            signal: .filterPanelOpened(.frontPage),
            rendered: .signal(name: "Search.filterPanelOpened", parameters: ["Search.surface": "frontpage"])
        ),
        SignalRenderingFixture(
            signal: .quickSearchPanelOpened(.searchRoot),
            rendered: .signal(name: "Search.quickSearchPanelOpened", parameters: ["Search.surface": "searchRoot"])
        ),
        SignalRenderingFixture(
            signal: .savedSearchUsed,
            rendered: .signal(name: "Search.quickSearchWordUsed", parameters: [:])
        ),
        SignalRenderingFixture(
            signal: .tagTapped(namespace: .female),
            rendered: .signal(name: "Search.tagTapped", parameters: ["Gallery.tagNamespace": "female"])
        ),
        SignalRenderingFixture(
            signal: .readingSessionEnded(pagesRead: .twentyOneToFifty, duration: .oneToFiveMinutes),
            rendered: .signal(name: "Reading.sessionEnded", parameters: [
                "Reading.pagesRead": "21-50",
                "Reading.duration": "1-5m"
            ])
        ),
        SignalRenderingFixture(
            signal: .downloadStateChanged(.failed),
            rendered: .signal(name: "Download.stateChanged", parameters: ["Download.outcome": "failed"])
        ),
        // The one signal that is not a plain signal: it routes to the SDK's error preset, so the
        // identifier is the closed `AppErrorKind` spelling and the free-form `message:` parameter
        // the preset also offers is never reached. The sentinel rides in the error's payload.
        SignalRenderingFixture(
            signal: .errorSurfaced(.init(.copyrightClaim(sentinel)), screen: .reading),
            rendered: .error(id: "copyrightClaim", category: .appState, parameters: ["Error.screen": "reading"])
        ),
        SignalRenderingFixture(
            signal: .loginFailed(.captchaRequired),
            rendered: .signal(name: "Account.loginFailed", parameters: [
                "Account.loginFailureKind": "captchaRequired"
            ])
        ),
        SignalRenderingFixture(
            signal: .cloudflareChallengeEncountered,
            rendered: .signal(name: "Account.cloudflareChallengeEncountered", parameters: [:])
        ),
        // The 3.0 flows (20-12, signed off): first launch, the analytics choice, and comment moderation.
        // Every value is a closed enum's spelling; the report signal carries its outcome only (owner decision).
        SignalRenderingFixture(
            signal: .firstLaunchCompleted(level: .basic),
            rendered: .signal(name: "FirstLaunch.completed", parameters: ["Analytics.level": "basic"])
        ),
        SignalRenderingFixture(
            signal: .analyticsLevelChanged(from: .minimal, toLevel: .full),
            rendered: .signal(name: "Analytics.levelChanged", parameters: [
                "Analytics.from": "minimal",
                "Analytics.to": "full"
            ])
        ),
        SignalRenderingFixture(
            signal: .commentReportOutcome(.reportPageOpened),
            rendered: .signal(name: "Moderation.reportOutcome", parameters: [
                "Moderation.reportOutcome": "reportPageOpened"
            ])
        ),
        SignalRenderingFixture(
            signal: .commentPosterBlocked,
            rendered: .signal(name: "Moderation.posterBlocked", parameters: [:])
        ),
        SignalRenderingFixture(
            signal: .commentPosterUnblocked(from: .blockedUsers),
            rendered: .signal(name: "Moderation.posterUnblocked", parameters: [
                "Moderation.unblockSurface": "blockedUsers"
            ])
        ),
        SignalRenderingFixture(
            signal: .blockedCommentShown,
            rendered: .signal(name: "Moderation.blockedCommentShown", parameters: [:])
        ),
        SignalRenderingFixture(
            signal: .commentPostingWarningAnswered(.postAnyway),
            rendered: .signal(name: "Moderation.postingWarningAnswered", parameters: [
                "Moderation.postingChoice": "postAnyway"
            ])
        )
    ]

    // The whole analytics vocabulary a reducer can reach is twenty signals wide: thirteen, and the
    // seven the 3.0 flows added (20-12). Pinning the number here is what makes the sweeps below
    // exhaustive: a case added without a fixture fails this assertion rather than slipping through
    // untested.
    @Test
    func theVocabularyIsTwentySignalsWide() {
        #expect(Self.fixtures.count == 20)
    }

    // The whole dictionary is compared, not a key-by-key spot check. A spot check would let an
    // unexpected extra parameter through, which is exactly the leak shape this suite exists to
    // catch — a future change adding one more key would pass every assertion that only looks up
    // the keys it already knows about.
    @Test(arguments: AnalyticsSignalRenderingTests.fixtures)
    func everySignalRendersToItsPinnedWireForm(fixture: SignalRenderingFixture) {
        #expect(fixture.signal.rendered == fixture.rendered)
    }

    // A tag whose namespace the app does not recognize was scraped under text that may not be
    // reproduced, so it renders under the same anonymous spelling the per-gallery counts use.
    @Test
    func anUnrecognizedTagNamespaceRendersToTheAnonymousSpelling() {
        let rendered = AnalyticsSignal.tagTapped(namespace: nil).rendered

        #expect(rendered == .signal(name: "Search.tagTapped", parameters: ["Gallery.tagNamespace": "unrecognized"]))
    }

    // The SDK reserves the `TelemetryDeck.` name prefix and this exact parameter-key set, matched
    // case-insensitively (the SDK's `ValidationProcessor`, SwiftSDK 3.0.1). A collision
    // is only *logged* by the SDK — the signal is still sent, silently shadowing device metadata —
    // so it has to be caught here rather than at runtime.
    private static let reservedKeys = [
        "type", "clientUser", "appID", "sessionID", "floatValue", "receivedAt", "isTestMode",
        "newSessionBegan", "platform",
        "systemVersion", "majorSystemVersion", "majorMinorSystemVersion", "appVersion",
        "buildNumber", "isSimulator", "isDebug", "isTestFlight", "isAppStore", "modelName",
        "architecture", "operatingSystem", "targetEnvironment", "locale", "region", "appLanguage",
        "preferredLanguage", "telemetryClientVersion", "extensionIdentifier"
    ]

    private static let reservedNamePrefix = "TelemetryDeck."

    private static func isIngestIdentifier(_ value: String) -> Bool {
        !value.isEmpty && value.unicodeScalars.allSatisfy({
            switch $0 {
            case "A"..."Z", "a"..."z", "0"..."9", ".", "_", "-": true
            default: false
            }
        })
    }

    @Test
    func noRenderedKeyCollidesWithAReservedKeyAndNoNameCarriesTheReservedPrefix() {
        let lowercasedReserved = Set(Self.reservedKeys.map({ $0.lowercased() }))

        // Guards against a vacuous pass: an empty fixture list would satisfy both loops below
        // without inspecting a single rendered key or name.
        #expect(Self.fixtures.isEmpty == false)

        for fixture in Self.fixtures {
            let rendered = fixture.signal.rendered

            #expect(Self.name(of: rendered)?.hasPrefix(Self.reservedNamePrefix) != true)
            #expect(Self.name(of: rendered).map(Self.isIngestIdentifier) != false)

            for key in Self.parameterKeys(of: rendered) {
                #expect(
                    lowercasedReserved.contains(key.lowercased()) == false,
                    "rendered key \(key) collides with a reserved SDK key"
                )
                #expect(Self.isIngestIdentifier(key), "rendered key \(key) is not a legal SDK identifier")
            }
        }
    }

    // The D-06 never-send guarantee as a test rather than a review convention. Every fixture was
    // built from inputs whose content strings are the sentinel — a tag list, a keyword, an error
    // payload. If the token appears in any rendered name, key or value, content survived the
    // reduction, and this fails.
    @Test
    func noSentinelSurvivesIntoAnyRenderedNameKeyOrValue() {
        #expect(Self.fixtures.isEmpty == false)

        for fixture in Self.fixtures {
            let rendered = fixture.signal.rendered

            for token in Self.allStrings(of: rendered) {
                #expect(
                    token.contains(Self.sentinel) == false,
                    "the sentinel survived into a rendered string: \(token)"
                )
            }
        }
    }

    // The moderation flows work on a comment's text, its poster's name and member ID, a report's details
    // and email, and a gallery's title and URL (20-12 §4). No new case can hold any of them, so this
    // sweeps every value of every new signal, in the raw, rendered and reflected form, for the probes
    // `ModerationLeakProbe` names. The flows' own reducer tests place the same probes in real state.
    @Test
    func noModerationProbeSurvivesIntoAnyNewSignal() {
        var signals: [AnalyticsSignal] = [.commentPosterBlocked, .blockedCommentShown]
        signals += AnalyticsLevel.allCases.map({ .firstLaunchCompleted(level: $0) })
        for from in AnalyticsLevel.allCases {
            signals += AnalyticsLevel.allCases.map({ .analyticsLevelChanged(from: from, toLevel: $0) })
        }
        signals += ReportOutcome.allCases.map({ .commentReportOutcome($0) })
        signals += UnblockSurface.allCases.map({ .commentPosterUnblocked(from: $0) })
        signals += PostingWarningChoice.allCases.map({ .commentPostingWarningAnswered($0) })

        // Guards against a vacuous pass: 2 + 3 + 9 + 4 + 2 + 2.
        #expect(signals.count == 22)

        for signal in signals {
            let strings = [String(describing: signal)]
                + Mirror(reflecting: signal).leafRenderings
                + Self.allStrings(of: signal.rendered)
            for probe in ModerationLeakProbe.all {
                #expect(
                    strings.contains(where: { $0.contains(probe) }) == false,
                    "a moderation probe survived into \(signal)"
                )
            }
        }
    }

    // MARK: Rendered accessors

    private static func name(of rendered: AnalyticsSignal.Rendered) -> String? {
        switch rendered {
        case .signal(let name, _):
            name

        case .error:
            nil
        }
    }

    private static func parameterKeys(of rendered: AnalyticsSignal.Rendered) -> [String] {
        switch rendered {
        case .signal(_, let parameters):
            Array(parameters.keys)

        case .error(_, _, let parameters):
            Array(parameters.keys)
        }
    }

    // Every string that crosses the boundary: the name or error id, the category spelling, and
    // every parameter key and value. This is the surface the sentinel sweep must inspect in full.
    private static func allStrings(of rendered: AnalyticsSignal.Rendered) -> [String] {
        switch rendered {
        case .signal(let name, let parameters):
            [name] + parameters.keys + parameters.values

        case .error(let id, let category, let parameters):
            [id, category.rawValue] + parameters.keys + parameters.values
        }
    }
}
