import AppModels
import AppTools
@testable import CrashReporting
import Foundation
import Sentry
import Testing

/// One redaction case. A named struct rather than a positional tuple: the tables below are long, and
/// `.0`/`.1` reads would carry no meaning at the assertion site.
struct RedactionCase: Sendable, CustomTestStringConvertible {
    let input: String
    let expected: String

    var testDescription: String { "\(input) -> \(expected)" }
}

/// The bundle identifier a crash was stored with, and the one its report may carry.
struct ReleaseCase: Sendable, CustomTestStringConvertible {
    let channel: DistributionChannel
    let stored: String
    let expected: String

    var testDescription: String { "\(channel): \(stored) -> \(expected)" }
}

@Suite
struct CrashReportScrubberTests {
    // MARK: Whole-event behavior

    @Test
    func scrubReturnsTheSameEventAndKeepsItsCrashStructure() {
        let event = Event()
        let exception = Exception(value: "boom", type: "EXC_BAD_ACCESS")
        let frame = Frame()
        frame.function = "crashHere"
        exception.stacktrace = SentryStacktrace(frames: [frame], registers: [:])
        event.exceptions = [exception]
        let thread = SentryThread(threadId: 1)
        thread.stacktrace = SentryStacktrace(frames: [frame], registers: [:])
        event.threads = [thread]
        let image = DebugMeta()
        image.debugID = "ABCD"
        event.debugMeta = [image]

        let scrubbed = CrashReportScrubber.scrub(event)

        #expect(scrubbed === event)
        #expect(scrubbed.exceptions?.count == 1)
        #expect(scrubbed.exceptions?.first?.stacktrace?.frames.first?.function == "crashHere")
        #expect(scrubbed.threads?.count == 1)
        #expect(scrubbed.debugMeta?.first?.debugID == "ABCD")
    }

    @Test
    func scrubClearsUserBreadcrumbsRequestTagsAndExtra() {
        let event = Event()
        event.user = Sentry.User(userId: "someone")
        event.breadcrumbs = [Breadcrumb(level: .info, category: "ui.click")]
        let request = SentryRequest()
        request.url = "https://example.com/private"
        event.request = request
        event.tags = ["gallery": "2345678"]
        event.extra = ["token": "abcdef"]

        CrashReportScrubber.scrub(event)

        #expect(event.user == nil)
        #expect(event.breadcrumbs == nil)
        #expect(event.request == nil)
        #expect(event.tags == nil)
        #expect(event.extra == nil)
    }

    // MARK: Contexts

    @Test
    func scrubKeepsExactlyTheReviewedContexts() {
        let event = Event()
        event.context = [
            "app": ["app_name": "EhPanda"],
            "culture": ["locale": "ja_JP"],
            "device": ["model": "iPhone18,1"],
            "os": ["name": "iOS"],
            "trace": ["trace_id": "0123"],
            "custom": ["key": "value"],
            "NSException": ["userInfo": "free text from an uncaught exception"],
            "runtime": ["name": "Swift"]
        ]

        CrashReportScrubber.scrub(event)

        #expect(Set((event.context ?? [:]).keys) == ["app", "culture", "device", "os", "trace"])
        #expect(event.context?["device"]?["model"] as? String == "iPhone18,1")
    }

    @Test
    func scrubRemovesTheDeviceAppHashAndKeepsTheOtherAppKeys() {
        let event = Event()
        event.context = ["app": ["device_app_hash": "0123abcd", "app_name": "EhPanda", "app_version": "3.0.0"]]

        CrashReportScrubber.scrub(event)

        #expect(event.context?["app"]?["device_app_hash"] == nil)
        #expect(event.context?["app"]?["app_name"] as? String == "EhPanda")
        #expect(event.context?["app"]?["app_version"] as? String == "3.0.0")
    }

    @Test
    func scrubLeavesAnEventWithoutContextsWithoutContexts() {
        let event = Event()

        CrashReportScrubber.scrub(event)

        #expect(event.context == nil)
    }

    // MARK: Free text in the event

    @Test
    func scrubRedactsTheMessage() throws {
        let event = Event()
        let message = SentryMessage(formatted: "failed https://e-hentai.org/g/1/abcdef1234/ for alice@example.com")
        message.message = "failed %@ for %@"
        message.params = ["https://exhentai.org/s/0123456789/2345678-1", "alice@example.com"]
        event.message = message

        CrashReportScrubber.scrub(event)

        let scrubbed = try #require(event.message)
        #expect(scrubbed.formatted == "failed [redacted] for [redacted]")
        #expect(scrubbed.message == "failed %@ for %@")
        #expect(scrubbed.params == ["[redacted]", "[redacted]"])
    }

    @Test
    func scrubRedactsEveryExceptionValue() {
        let event = Event()
        event.exceptions = [
            Exception(value: "load https://e-hentai.org/g/1/abcdef1234/", type: "A"),
            Exception(value: "peer 192.168.1.10 refused", type: "B"),
            Exception(value: nil, type: "C")
        ]

        CrashReportScrubber.scrub(event)

        #expect(event.exceptions?.map(\.value) == ["load [redacted]", "peer [redacted] refused", nil])
    }

    @Test
    func scrubRedactsEveryStringAtAnyDepthOfMechanismData() throws {
        let mechanism = Mechanism(type: "signal")
        mechanism.data = [
            "crash_info_messages": ["opened https://e-hentai.org/g/1/abcdef1234/", "from /Users/alice/x"],
            "nested": ["list": [["deep": "mail alice@example.com"]]],
            "signal": ["number": 11, "handled": false, "name": "SIGSEGV"]
        ]
        let exception = Exception(value: "boom", type: "EXC_BAD_ACCESS")
        exception.mechanism = mechanism
        let event = Event()
        event.exceptions = [exception]

        CrashReportScrubber.scrub(event)

        let data = try #require(event.exceptions?.first?.mechanism?.data)
        #expect(data["crash_info_messages"] as? [String] == ["opened [redacted]", "from [redacted]"])
        let nested = try #require(data["nested"] as? [String: Any])
        let list = try #require(nested["list"] as? [[String: Any]])
        #expect(list.first?["deep"] as? String == "mail [redacted]")
        let signal = try #require(data["signal"] as? [String: Any])
        #expect(signal["number"] as? Int == 11)
        #expect(signal["handled"] as? Bool == false)
        #expect(signal["name"] as? String == "SIGSEGV")
    }

    // MARK: Free text rules

    @Test(arguments: [
        RedactionCase(input: "see https://e-hentai.org/g/2345678/abcdef1234/ now", expected: "see [redacted] now"),
        RedactionCase(input: "https://exhentai.org/s/0123456789/2345678-1", expected: "[redacted]"),
        RedactionCase(input: "https://api.e-hentai.org/api.php", expected: "[redacted]"),
        RedactionCase(
            input: "https://abcd.efgh.hath.network:443/h/0123/keystamp=1/x.webp",
            expected: "[redacted]"
        ),
        RedactionCase(input: "ehpanda://gallery/2345678", expected: "[redacted]"),
        RedactionCase(input: "file:///Users/alice/Library/x", expected: "[redacted]")
    ])
    func redactsUrls(_ fixture: RedactionCase) {
        #expect(CrashReportScrubber.redact(fixture.input) == fixture.expected)
    }

    @Test(arguments: [
        RedactionCase(input: "load e-hentai.org/g/2345678/abcdef1234/", expected: "load [redacted]"),
        RedactionCase(input: "EXHENTAI.ORG/s/0123456789/2345678-1", expected: "[redacted]"),
        RedactionCase(input: "forums.e-hentai.org", expected: "[redacted]"),
        RedactionCase(input: "api.exhentai.org:443/api.php?x=1", expected: "[redacted]"),
        RedactionCase(input: "the e-hentai parser", expected: "the e-hentai parser")
    ])
    func redactsSchemeLessSiteHosts(_ fixture: RedactionCase) {
        #expect(CrashReportScrubber.redact(fixture.input) == fixture.expected)
    }

    @Test
    func redactsTheCredentialCookies() {
        let member = Defaults.Cookie.ipbMemberId
        let hash = Defaults.Cookie.ipbPassHash
        let igneous = Defaults.Cookie.igneous
        let input = "Cookie: \(member)=1234567; \(hash)=0123456789abcdef0123456789abcdef; "
            + "\(igneous)=abcdef012; \(Defaults.Cookie.ignoreOffensive)=1"

        let output = CrashReportScrubber.redact(input)

        #expect(output == "Cookie: [redacted]; [redacted]; [redacted]; nw=1")
    }

    @Test
    func redactsAJsonShapedCredentialCookie() {
        let output = CrashReportScrubber.redact("{\"\(Defaults.Cookie.ipbPassHash)\": \"0123abcd\"}")

        #expect(!output.contains("0123abcd"))
        #expect(!output.contains(Defaults.Cookie.ipbPassHash))
    }

    @Test(arguments: [
        RedactionCase(input: "alice@example.com", expected: "[redacted]"),
        RedactionCase(input: "user@localhost", expected: "[redacted]"),
        RedactionCase(input: "mail alice.b+tag@mail.example.co.jp now", expected: "mail [redacted] now"),
        RedactionCase(input: "@objc", expected: "@objc"),
        RedactionCase(
            input: "-[NSObject doesNotRecognizeSelector:]",
            expected: "-[NSObject doesNotRecognizeSelector:]"
        )
    ])
    func redactsEmailAddresses(_ fixture: RedactionCase) {
        #expect(CrashReportScrubber.redact(fixture.input) == fixture.expected)
    }

    @Test(arguments: [
        RedactionCase(input: "192.168.1.10", expected: "[redacted]"),
        RedactionCase(input: "at 10.0.0.1.", expected: "at [redacted]."),
        RedactionCase(input: "1.1.1.1,2.2.2.2", expected: "[redacted],[redacted]"),
        RedactionCase(input: "1.2.3.4.5", expected: "1.2.3.4.5"),
        RedactionCase(input: "27.2.1", expected: "27.2.1"),
        RedactionCase(input: "v1.2.3.4", expected: "v1.2.3.4")
    ])
    func redactsIPv4Addresses(_ fixture: RedactionCase) {
        #expect(CrashReportScrubber.redact(fixture.input) == fixture.expected)
    }

    @Test(arguments: [
        RedactionCase(input: "2001:db8:85a3:0:0:8a2e:370:7334", expected: "[redacted]"),
        RedactionCase(input: "2001:db8::1", expected: "[redacted]"),
        RedactionCase(input: "::1", expected: "[redacted]"),
        RedactionCase(input: "fe80::1%en0", expected: "[redacted]"),
        RedactionCase(input: "::ffff:192.0.2.1", expected: "[redacted]"),
        RedactionCase(input: "bind to [2001:db8::1] failed", expected: "bind to [[redacted]] failed"),
        RedactionCase(input: "12:34:56", expected: "12:34:56"),
        RedactionCase(
            input: "Swift/Array.swift:418: Fatal error: Index out of range",
            expected: "Swift/Array.swift:418: Fatal error: Index out of range"
        )
    ])
    func redactsIPv6Addresses(_ fixture: RedactionCase) {
        #expect(CrashReportScrubber.redact(fixture.input) == fixture.expected)
    }

    // MARK: File paths in free text

    @Test(arguments: [
        RedactionCase(
            input: "open /var/mobile/Containers/Data/Application/0B1C/Documents/Downloads/"
                + "[1234567_abcdef0123] Secret Title/12.jpg failed",
            expected: "open [redacted]"
        ),
        RedactionCase(
            input: "file=/private/var/mobile/Containers/Data/Application/0B1C/Documents/Secret Title/manifest.json",
            expected: "file=[redacted]"
        ),
        RedactionCase(input: "/Users/alice/Library/Containers/app.ehpanda/Data/Secret Title", expected: "[redacted]"),
        RedactionCase(
            input: "at /Users/alice/Library/Developer/CoreSimulator/Devices/X/data/Secret Title/12.jpg",
            expected: "at [redacted]"
        ),
        RedactionCase(input: "~/Library/Containers/app.ehpanda/Secret Title", expected: "~[redacted]"),
        RedactionCase(input: "move \"/Volumes/Secret Disk/Secret Title\"", expected: "move \"[redacted]"),
        RedactionCase(input: "path='/tmp/Secret Title' is busy", expected: "path='[redacted]"),
        RedactionCase(input: "NSFilePath=(/Library/Caches/Secret Title)", expected: "NSFilePath=([redacted]"),
        RedactionCase(input: "パス/opt/Secret Title", expected: "パス[redacted]"),
        RedactionCase(input: "ファイル/var/mobile/Secret Title", expected: "ファイル[redacted]"),
        RedactionCase(input: "read/private/var/Secret Title", expected: "read[redacted]"),
        RedactionCase(
            input: "open %2Fvar%2Fmobile%2FContainers%2FSecret%20Title",
            expected: "open [redacted]"
        ),
        RedactionCase(input: "u=%2FUsers%2Falice%2FSecret+Title now", expected: "u=[redacted]"),
        RedactionCase(input: "u=%252Fvar%252Fmobile%252FSecret Title", expected: "u=[redacted]"),
        RedactionCase(input: "path%3D%2Fdata%2FSecret Title", expected: "path%3D[redacted]"),
        RedactionCase(
            input: "/var/mobile/Containers/%5B1234567_abcdef0123%5D%20Secret%20Title/12.jpg",
            expected: "[redacted]"
        ),
        RedactionCase(
            input: "{\"path\":\"\\/var\\/mobile\\/Secret Title\"}",
            expected: "{\"path\":\"[redacted]"
        ),
        RedactionCase(
            input: "file:///var/mobile/Containers/Downloads/[1234567_abcdef0123] Secret Title/12.jpg",
            expected: "[redacted]"
        ),
        RedactionCase(input: "NSURL=file:/Data/Secret Title", expected: "NSURL=[redacted]"),
        RedactionCase(input: "file%3A%2F%2F%2FData%2FSecret Title", expected: "[redacted]"),
        RedactionCase(input: "/Users/alice", expected: "[redacted]"),
        RedactionCase(input: "open //tmp/Secret Title", expected: "open [redacted]"),
        RedactionCase(input: "path%253D%252Fdata%252FSecret Title", expected: "path%253D[redacted]")
    ])
    func redactsAbsoluteFilePathsThroughTheEndOfTheLine(_ fixture: RedactionCase) {
        #expect(CrashReportScrubber.redact(fixture.input) == fixture.expected)
    }

    @Test
    func redactsEachLineOnItsOwn() {
        let input = "EhPanda/File.swift:12: Fatal error: cannot open /var/mobile/Secret Title\r\n"
            + "No such file\n[1234567_abcdef0123] Secret Title\nIndex out of range"

        let output = CrashReportScrubber.redact(input)

        #expect(
            output == "EhPanda/File.swift:12: Fatal error: cannot open [redacted]\n"
                + "No such file\n[redacted]\nIndex out of range"
        )
    }

    @Test
    func aUnicodeLineSeparatorDoesNotEndARedactedLine() {
        let output = CrashReportScrubber.redact("open /var/mobile/Secret\u{2028}Title")

        #expect(output == "open [redacted]")
    }

    @Test(arguments: [
        "EhPanda/File.swift:12: Fatal error: Index out of range",
        "DownloadClient/DownloadStore.swift:418: Fatal error: Unexpectedly found nil while unwrapping",
        "Swift/ContiguousArrayBuffer.swift:691: Fatal error: Index out of range",
        "Could not cast value of type 'Swift.Optional<Swift.Int>' (0x1f0) to 'Swift.String' (0x2a0).",
        "*** -[__NSArrayM objectAtIndexedSubscript:]: index 3 beyond bounds [0 .. 2]",
        "1 / 2 and/or n/a, Asia/Shanghai",
        "Darwin Kernel Version 27.0.0: root:xnu-12377.1.9~141/RELEASE_ARM64_T8150",
        "The operation couldn’t be completed. (NSCocoaErrorDomain error 4.)",
        "Signal 5, Code 0 at 0x0000000104a3c000"
    ])
    func keepsTextWithoutAPathOrAName(_ text: String) {
        #expect(CrashReportScrubber.redact(text) == text)
    }

    // MARK: Gallery folder names and keys

    @Test(arguments: [
        RedactionCase(input: "[1234567_abcdef0123] Secret Title", expected: "[redacted]"),
        RedactionCase(
            input: "NSFilePath = [1234567_abcdef0123] Secret Title/(x) \"y\" [z] 秘密",
            expected: "NSFilePath = [redacted]"
        ),
        RedactionCase(input: "folder [unknown_unknown] Secret Title", expected: "folder [redacted]"),
        RedactionCase(input: "Default/%5B1234567_abcdef0123%5D%20Secret%20Title", expected: "Default/[redacted]"),
        RedactionCase(input: "1234567_abcdef0123 Secret Title", expected: "[redacted]"),
        RedactionCase(input: "/g/1234567/abcdef0123/", expected: "[redacted]"),
        RedactionCase(input: "route g/1234567/abcdef0123/ missing", expected: "route [redacted]"),
        RedactionCase(input: "route%2Fg%2F1234567%2Fabcdef0123", expected: "route%2F[redacted]"),
        RedactionCase(input: "route%252Fg%252F1234567%252Fabcdef0123", expected: "route%252F[redacted]"),
        RedactionCase(input: "g\\/1234567\\/abcdef0123", expected: "[redacted]"),
        RedactionCase(input: "mpv/1234567/abcdef0123", expected: "[redacted]"),
        RedactionCase(input: "page s/0123456789/2345678-1 missing", expected: "page [redacted]"),
        RedactionCase(input: "query gid=1234567&t=abcdef0123", expected: "query [redacted]"),
        RedactionCase(input: "query t=abcdef0123&gid=1234567", expected: "query [redacted]"),
        RedactionCase(input: "gid%3D1234567%26t%3Dabcdef0123", expected: "[redacted]"),
        RedactionCase(input: "Key(gid: \"1234567\", token: \"abcdef0123\")", expected: "Key([redacted]"),
        RedactionCase(input: "{\"gidlist\":[[1234567,\"abcdef0123\"]]}", expected: "{\"[redacted]"),
        RedactionCase(input: "bad token: abcdef0123", expected: "bad [redacted]")
    ])
    func redactsGalleryFolderNamesAndKeys(_ fixture: RedactionCase) {
        #expect(CrashReportScrubber.redact(fixture.input) == fixture.expected)
    }

    // MARK: Quoted names

    @Test(arguments: [
        RedactionCase(
            input: "The file “Secret Page.jpg” couldn’t be opened because there is no such file.",
            expected: "The file [redacted]"
        ),
        RedactionCase(input: "“Secret Title” couldn’t be removed.", expected: "[redacted]"),
        RedactionCase(
            input: "Die Datei „Secret Page.jpg“ konnte nicht geöffnet werden, da sie nicht existiert.",
            expected: "Die Datei [redacted]"
        ),
        RedactionCase(input: "„Secret Title“ konnte nicht entfernt werden.", expected: "[redacted]"),
        RedactionCase(input: "ファイル“Secret Page.jpg”は存在しないため、開けませんでした。", expected: "ファイル[redacted]"),
        RedactionCase(input: "“Secret Title”を削除できませんでした。", expected: "[redacted]"),
        RedactionCase(
            input: "파일이 존재하지 않기 때문에 ‘Secret Page.jpg’ 파일을 열 수 없습니다.",
            expected: "파일이 존재하지 않기 때문에 [redacted]"
        ),
        RedactionCase(input: "‘Secret Title’을(를) 제거할 수 없습니다.", expected: "[redacted]"),
        RedactionCase(input: "未能打开文件“Secret Page.jpg”，因为它不存在。", expected: "未能打开文件[redacted]"),
        RedactionCase(input: "未能移除“Secret Title”。", expected: "未能移除[redacted]"),
        RedactionCase(input: "無法打開檔案「Secret Page.jpg」，因為沒有此檔案。", expected: "無法打開檔案[redacted]"),
        RedactionCase(input: "無法移除「Secret Title」。", expected: "無法移除[redacted]"),
        RedactionCase(input: "『Secret Title』", expected: "[redacted]"),
        RedactionCase(input: "« Secret Title »", expected: "[redacted]"),
        RedactionCase(input: "“\u{3099}Secret Title”", expected: "[redacted]"),
        RedactionCase(
            input: "NSLocalizedDescription = \"The file \\U201cSecret Title\\U201d couldn\\U2019t be opened.\";",
            expected: "NSLocalizedDescription = \"The file [redacted]"
        ),
        RedactionCase(input: "\\U300cSecret Title\\U300d", expected: "[redacted]")
    ])
    func redactsQuotedNames(_ fixture: RedactionCase) {
        #expect(CrashReportScrubber.redact(fixture.input) == fixture.expected)
    }

    @Test(arguments: ["en", "en_GB", "de", "ja", "ko", "zh_CN", "zh_TW", "zh_HK"])
    func redactsEveryQuotedNameOfFoundationsErrorTexts(_ localization: String) throws {
        let templates = try ["FoundationErrors", "Error"].flatMap({ table in
            try Self.foundationStrings(table: table, localization: localization)
        })
        let quotedPlaceholder = #/(?<quote>[[\p{Pi}\p{Ps}"]--[(（]])%(?:\d\$)?@/#
        let placeholder = #/%(?:\d\$)?@/#
        var checked = 0

        for template in templates where template.contains(quotedPlaceholder) {
            let message = template
                .replacing(quotedPlaceholder, with: { "\($0.output.quote)Secret Title" })
                .replacing(placeholder, with: "x")
            #expect(!CrashReportScrubber.redact(message).contains("Secret"), "\(message)")
            checked += 1
        }

        #expect(checked > 50)
    }

    @Test
    func redactsTheErrorsFoundationThrowsForAGalleryFolder() {
        let folder = URL(filePath: "/var/missing/[1234567_abcdef0123] Secret Title")

        do {
            _ = try Data(contentsOf: folder.appending(path: "Secret Page.jpg"))
            Issue.record("The read of a missing file succeeded")
        } catch {
            for text in ["\(error)", error.localizedDescription, String(reflecting: error)] {
                let output = CrashReportScrubber.redact(text)
                #expect(!output.contains("Secret"), "\(text)")
                #expect(!output.contains("abcdef0123"), "\(text)")
            }
        }
    }

    // MARK: Hosts

    @Test
    func redactsEveryHostOfDefaultsWithoutAScheme() throws {
        let hosts = try Self.hostsInDefaults()
        #expect(hosts.isSuperset(of: ["e-hentai.org", "exhentai.org", "ehgt.org"]))

        for host in hosts.union(["hath.network", "abcd.efgh.hath.network:443"]) {
            #expect(CrashReportScrubber.redact("load \(host)/w/00/123-abc.webp now") == "load [redacted] now")
            #expect(CrashReportScrubber.redact("画像\(host.uppercased())") == "画像[redacted]")
        }
    }

    @Test(arguments: [
        RedactionCase(input: "failed for ehgt.org/w/00/123/45-abc.webp", expected: "failed for [redacted]"),
        RedactionCase(input: "gt0.ehgt.org%2Fw%2F00%2Fabc.webp", expected: "[redacted]"),
        RedactionCase(input: "//ul.ehgt.org/w/abc.webp", expected: "[redacted]"),
        RedactionCase(input: "u%3Dehgt.org%2Fw%2Fabc.webp", expected: "u%3D[redacted]"),
        RedactionCase(input: "ehgt.org\\/w\\/abc.webp", expected: "[redacted]"),
        RedactionCase(input: "load 192.0.2.7:4430/h/0123/abc.webp now", expected: "load [redacted] now"),
        RedactionCase(input: "the hath network", expected: "the hath network")
    ])
    func redactsImageHosts(_ fixture: RedactionCase) {
        #expect(CrashReportScrubber.redact(fixture.input) == fixture.expected)
    }

    // MARK: Signing identifiers

    @Test(arguments: [
        RedactionCase(input: "app.ehpanda", expected: "app.ehpanda"),
        RedactionCase(input: "The app is app.ehpanda.", expected: "The app is app.ehpanda."),
        RedactionCase(input: "app.ehpanda.beta", expected: "app.ehpanda.beta"),
        RedactionCase(input: "app.ehpanda.store", expected: "app.ehpanda.store"),
        RedactionCase(input: "open app.ehpanda.ABCDE12345 now", expected: "open app.ehpanda.[redacted] now"),
        RedactionCase(input: "app.ehpanda.ABCDEFGHIJ", expected: "app.ehpanda.[redacted]"),
        RedactionCase(input: "app.ehpanda.beta.ABCDE12345", expected: "app.ehpanda.beta.[redacted]"),
        RedactionCase(input: "app.ehpanda.ABCDE12345.ShareExtension", expected: "app.ehpanda.[redacted]"),
        RedactionCase(input: "app.ehpanda.ShareExtension.ABCDE12345", expected: "app.ehpanda.[redacted]"),
        RedactionCase(input: "app.ehpanda.ABCDE12345.continued.*", expected: "app.ehpanda.[redacted]"),
        RedactionCase(input: "app.ehpanda.alice", expected: "app.ehpanda.[redacted]"),
        RedactionCase(input: "group.app.ehpanda.ABCDE12345", expected: "[redacted].app.ehpanda.[redacted]"),
        RedactionCase(
            input: "keychain group ABCDE12345.app.ehpanda.ABCDE12345 missing",
            expected: "keychain group [redacted].app.ehpanda.[redacted] missing"
        ),
        RedactionCase(input: "ABCDE12345.*", expected: "[redacted].*"),
        RedactionCase(input: "ABCDEFGHIJ.com.example.shared", expected: "[redacted].com.example.shared"),
        RedactionCase(input: "TeamIdentifier=ABCDE12345", expected: "TeamIdentifier=[redacted]"),
        RedactionCase(input: "team_ABCDE12345", expected: "team_[redacted]"),
        RedactionCase(input: "1797931084 of ABCDEFGHIJ", expected: "1797931084 of ABCDEFGHIJ")
    ])
    func redactsSigningIdentifiers(_ fixture: RedactionCase) {
        #expect(CrashReportScrubber.redact(fixture.input) == fixture.expected)
    }

    @Test(arguments: [
        ReleaseCase(channel: .altstore, stored: "app.ehpanda.ABCDE12345", expected: "app.ehpanda"),
        ReleaseCase(channel: .sidestore, stored: "app.ehpanda.ABCDE12345", expected: "app.ehpanda"),
        ReleaseCase(channel: .github, stored: "com.example.renamed", expected: "app.ehpanda"),
        ReleaseCase(channel: .github, stored: "app.ehpanda", expected: "app.ehpanda"),
        ReleaseCase(channel: .beta, stored: "app.ehpanda.beta.ABCDE12345", expected: "app.ehpanda.beta"),
        ReleaseCase(channel: .altstorePAL, stored: "app.ehpanda.store", expected: "app.ehpanda.store")
    ])
    func theReleaseAndTheAppIdentifierAreTheAppsOwn(_ fixture: ReleaseCase) throws {
        let options = CrashReporter.options(
            dsn: "https://0123456789abcdef0123456789abcdef@o0.ingest.example.invalid/0",
            channel: fixture.channel
        )
        let beforeSend = try #require(options.beforeSend)
        let event = Event()
        event.releaseName = "\(fixture.stored)@3.1.0+170"
        event.dist = "170"
        event.environment = fixture.channel.rawValue
        event.context = ["app": ["app_identifier": fixture.stored, "app_version": "3.1.0", "app_build": "170"]]

        _ = beforeSend(event)

        #expect(event.releaseName == "\(fixture.expected)@3.1.0+170")
        #expect(event.dist == "170")
        #expect(event.environment == fixture.channel.rawValue)
        #expect(event.context?["app"]?["app_identifier"] as? String == fixture.expected)
        #expect(event.context?["app"]?["app_version"] as? String == "3.1.0")
        #expect(event.context?["app"]?["app_build"] as? String == "170")
    }

    @Test
    func aReleaseWithoutAVersionIsDropped() {
        let event = Event()
        event.releaseName = "app.ehpanda.ABCDE12345"

        CrashReportScrubber.scrub(event)

        #expect(event.releaseName == nil)
    }

    @Test
    func theKeptContextsKeepWhatTheSystemWritesAndLoseASigningIdentifier() {
        let kernel = "Darwin Kernel Version 27.0.0: Thu Oct  1 20:11:48 PDT 2026; "
            + "root:xnu-12377.1.9~141/RELEASE_ARM64_T8150"
        let kept: [String: [String: String]] = [
            "app": [
                "app_id": "0123ABCD-4567-89EF-0123-456789ABCDEF",
                "app_start_time": "2026-12-22T10:22:09Z",
                "app_version": "3.1.0",
                "build_type": "enterprise"
            ],
            "device": ["model": "iPhone18,1", "model_id": "V53AP", "arch": "arm64e", "locale": "zh-Hant_TW"],
            "os": ["name": "iOS", "version": "27.2.1", "build": "24C5031a", "kernel_version": kernel],
            "trace": ["trace_id": "0123456789abcdef0123456789abcdef", "span_id": "0123456789abcdef"]
        ]
        let event = Event()
        event.context = kept
        event.context?["app"]?["app_name"] = "EhPanda ABCDE12345"

        CrashReportScrubber.scrub(event)

        #expect(event.context?["app"]?["app_name"] as? String == "EhPanda [redacted]")
        for (name, values) in kept {
            for (key, value) in values {
                #expect(event.context?[name]?[key] as? String == value, "\(name).\(key)")
            }
        }
    }

    // MARK: Code paths

    @Test(arguments: [
        RedactionCase(
            input: "/private/var/containers/Bundle/Application/01234567-89AB-CDEF-0123-456789ABCDEF/"
                + "EhPanda.app/EhPanda",
            expected: "/private/var/containers/Bundle/Application/EhPanda"
        ),
        RedactionCase(
            input: "/var/containers/Bundle/Application/01234567-89AB-CDEF-0123-456789ABCDEF/EhPanda.app/"
                + "Frameworks/libswiftCore.dylib",
            expected: "/var/containers/Bundle/Application/Frameworks/libswiftCore.dylib"
        ),
        RedactionCase(
            input: "/private/var/mobile/Containers/Data/Application/01234567-89AB-CDEF-0123-456789ABCDEF/"
                + "Documents/app.ehpanda.ABCDE12345.app/EhPanda",
            expected: "EhPanda"
        ),
        RedactionCase(
            input: "/private/var/containers/Bundle/Application/X/EhPanda.app/app.ehpanda.ABCDE12345.dylib",
            expected: "/private/var/containers/Bundle/Application/app.ehpanda.[redacted]"
        ),
        RedactionCase(input: "/usr/lib/swift/libswiftCore.dylib", expected: "/usr/lib/swift/libswiftCore.dylib"),
        RedactionCase(
            input: "/System/Library/Frameworks/Foundation.framework/Foundation",
            expected: "/System/Library/Frameworks/Foundation.framework/Foundation"
        ),
        RedactionCase(input: "/usr/lib/../../Users/alice/x.dylib", expected: "x.dylib"),
        RedactionCase(
            input: "/System/Volumes/Preboot/01234567-89AB-CDEF-0123-456789ABCDEF/usr/lib/x.dylib",
            expected: "x.dylib"
        ),
        RedactionCase(input: "/Applications/EhPanda.app/Contents/MacOS/EhPanda", expected: "EhPanda"),
        RedactionCase(input: "/Users/Alice Smith/Folder/EhPanda.app/Contents/MacOS/EhPanda", expected: "EhPanda"),
        RedactionCase(input: "/Volumes/Alice Disk/lib.dylib", expected: "lib.dylib"),
        RedactionCase(input: "EhPanda", expected: "EhPanda")
    ])
    func keepsTheImageNameWithoutPersonalFolders(_ fixture: RedactionCase) {
        let frame = Frame()
        frame.package = fixture.input
        let image = DebugMeta()
        image.codeFile = fixture.input
        let event = Event()
        event.stacktrace = SentryStacktrace(frames: [frame], registers: [:])
        event.debugMeta = [image]

        CrashReportScrubber.scrub(event)

        #expect(frame.package == fixture.expected)
        #expect(image.codeFile == fixture.expected)
    }

    @Test
    func keepsWhatSymbolicationMatchesAnImageBy() {
        let path = "/private/var/containers/Bundle/Application/X/EhPanda.app/EhPanda"
        let frame = Frame()
        frame.package = path
        frame.instructionAddress = "0x0000000104a3c123"
        frame.imageAddress = "0x0000000104a3c000"
        frame.inApp = true
        let image = DebugMeta()
        image.type = "macho"
        image.debugID = "0123ABCD-4567-89EF-0123-456789ABCDEF"
        image.imageAddress = "0x0000000104a3c000"
        image.imageVmAddress = "0x0000000100000000"
        image.imageSize = 4096
        image.codeFile = path
        let event = Event()
        event.stacktrace = SentryStacktrace(frames: [frame], registers: ["pc": "0x0000000104a3c123"])
        event.debugMeta = [image]

        CrashReportScrubber.scrub(event)

        #expect(frame.instructionAddress == "0x0000000104a3c123")
        #expect(frame.imageAddress == "0x0000000104a3c000")
        #expect(frame.inApp == true)
        #expect(event.stacktrace?.registers == ["pc": "0x0000000104a3c123"])
        #expect(image.type == "macho")
        #expect(image.debugID == "0123ABCD-4567-89EF-0123-456789ABCDEF")
        #expect(image.imageAddress == "0x0000000104a3c000")
        #expect(image.imageVmAddress == "0x0000000100000000")
        #expect(image.imageSize == 4096)
    }

    // MARK: Every field

    @Test
    func noFieldOfASerializedEventCarriesAPathOrAName() throws {
        let event = Self.eventCarryingTheMarkerInEveryField()

        CrashReportScrubber.scrub(event)

        let data = try JSONSerialization.data(withJSONObject: event.serialize(), options: [.sortedKeys])
        let serialized = try #require(String(data: data, encoding: .utf8))
        let marked = serialized
            .components(separatedBy: ",")
            .filter({ $0.localizedCaseInsensitiveContains("Secret") })
        #expect(marked == [])
        #expect(serialized.contains("EXC_BAD_ACCESS"))
        #expect(serialized.contains("crashHere"))
        #expect(serialized.contains("com.apple.main-thread"))
        #expect(serialized.contains("app.ehpanda@3.1.0+1"))
        #expect(!serialized.contains("ABCDE12345"))
    }

    @Test
    func thePathRuleRunsBeforeTheAddressRules() {
        let output = CrashReportScrubber.redact("/Users/alicehttps://example.com/private")

        #expect(output == "[redacted]")
    }

    @Test
    func aPathThatStraddlesTheCutIsRedactedBeforeIt() {
        let padding = String(repeating: "a", count: 290)

        let output = CrashReportScrubber.redact(padding + " /var/mobile/Secret Title")

        #expect(output == String((padding + " [redacted]").prefix(300)))
        #expect(!output.contains("Secret"))
    }

    @Test
    func redactCutsFreeTextAtThreeHundredCharacters() {
        #expect(CrashReportScrubber.redact(String(repeating: "x", count: 400)) == String(repeating: "x", count: 300))
        #expect(CrashReportScrubber.redact(String(repeating: "x", count: 300)).count == 300)
        #expect(CrashReportScrubber.redact(String(repeating: "x", count: 299)).count == 299)
    }

    @Test
    func redactionRunsBeforeTheCut() {
        let padding = String(repeating: "a", count: 290)

        let output = CrashReportScrubber.redact(padding + " https://e-hentai.org/g/1/abcdef1234/")

        #expect(output == String((padding + " [redacted]").prefix(300)))
        #expect(!output.contains("e-hen"))
    }

    // MARK: Paths

    @Test
    func scrubReducesEveryStackFramePackage() {
        func frame(package: String) -> Frame {
            let frame = Frame()
            frame.package = package
            return frame
        }
        let event = Event()
        let exception = Exception(value: "boom", type: "A")
        exception.stacktrace = SentryStacktrace(
            frames: [frame(package: "/Users/alice/exception.dylib")],
            registers: [:]
        )
        event.exceptions = [exception]
        let thread = SentryThread(threadId: 2)
        thread.stacktrace = SentryStacktrace(frames: [frame(package: "/Users/alice/thread.dylib")], registers: [:])
        event.threads = [thread]
        event.stacktrace = SentryStacktrace(frames: [frame(package: "/Users/alice/event.dylib")], registers: [:])

        CrashReportScrubber.scrub(event)

        #expect(event.exceptions?.first?.stacktrace?.frames.first?.package == "exception.dylib")
        #expect(event.threads?.first?.stacktrace?.frames.first?.package == "thread.dylib")
        #expect(event.stacktrace?.frames.first?.package == "event.dylib")
    }

    @Test
    func aSystemImagePathIsNotCut() {
        let path = "/System/Library/" + String(repeating: "d", count: 350) + "/Name"
        let image = DebugMeta()
        image.codeFile = path
        let event = Event()
        event.debugMeta = [image]

        CrashReportScrubber.scrub(event)

        #expect(image.codeFile == path)
    }
}

// MARK: Fixtures
extension CrashReportScrubberTests {
    /// The strings of one of Foundation's error tables. English has no `Error` table.
    private static func foundationStrings(table: String, localization: String) throws -> [String] {
        let bundle = Bundle(for: FileManager.self)
        if let url = bundle.url(
            forResource: table,
            withExtension: "strings",
            subdirectory: nil,
            localization: localization
        ) {
            let list = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil)
            let strings = try #require(list as? [String: Any])
            return strings.values.compactMap({ $0 as? String })
        }
        guard let loctableURL = bundle.url(forResource: table, withExtension: "loctable") else {
            return []
        }
        let plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: loctableURL), format: nil)
        let tableByLocale = try #require(plist as? [String: Any])
        guard let localized = tableByLocale[localization] as? [String: Any] else { return [] }
        return localized.values.compactMap({ $0 as? String })
    }

    private static func hostsInDefaults() throws -> Set<String> {
        let source = URL(filePath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "Sources/AppTools/Defaults.swift")
        let text = try String(contentsOf: source, encoding: .utf8)
        let literal = #/"https?://(?<host>[^/"]+)/#
        return Set(text.matches(of: literal).map({ String($0.output.host) }))
    }

    private static func markedFrame(_ marker: String) -> Frame {
        let frame = Frame()
        frame.function = "crashHere"
        frame.fileName = marker
        frame.module = marker
        frame.platform = marker
        frame.contextLine = marker
        frame.preContext = [marker]
        frame.postContext = [marker]
        frame.vars = [marker: marker, "nested": [["url": URL(filePath: "/var/Secret Title")]]]
        frame.package = "/Users/Secret Account/ABCDE12345/EhPanda.app/EhPanda"
        return frame
    }

    private static func eventCarryingTheMarkerInEveryField() -> Event {
        let marker = "group.app.ehpanda.ABCDE12345 /var/mobile/[1234567_abcdef0123] Secret Title"
        let mechanism = Mechanism(type: marker)
        mechanism.desc = marker
        mechanism.helpLink = marker
        mechanism.data = [marker: marker, "object": URL(filePath: marker), "set": Set([marker])]
        let meta = MechanismContext()
        meta.signal = ["name": marker]
        meta.machException = ["name": marker]
        meta.error = SentryNSError(domain: marker, code: 1)
        mechanism.meta = meta

        let exception = Exception(value: marker, type: marker)
        exception.module = marker
        exception.mechanism = mechanism
        exception.stacktrace = SentryStacktrace(frames: [markedFrame(marker)], registers: [:])

        let crash = Exception(value: "boom", type: "EXC_BAD_ACCESS")

        let thread = SentryThread(threadId: 1)
        thread.name = marker
        thread.stacktrace = SentryStacktrace(frames: [markedFrame(marker)], registers: [:])
        let mainThread = SentryThread(threadId: 0)
        mainThread.name = "com.apple.main-thread"

        let message = SentryMessage(formatted: marker)
        message.message = marker
        message.params = [marker]

        let image = DebugMeta()
        image.codeFile = "/Users/Secret Account/ABCDE12345/EhPanda.app/EhPanda"

        let request = SentryRequest()
        request.url = marker

        let event = Event()
        event.message = message
        event.exceptions = [exception, crash]
        event.threads = [thread, mainThread]
        event.stacktrace = SentryStacktrace(frames: [markedFrame(marker)], registers: [:])
        event.debugMeta = [image]
        event.fingerprint = ["{{ default }}", marker]
        event.transaction = marker
        event.logger = marker
        event.serverName = "Secret Computer"
        event.releaseName = "app.ehpanda.ABCDE12345@3.1.0+1"
        event.modules = [marker: marker]
        event.tags = ["tag": marker]
        event.extra = ["extra": marker]
        event.user = Sentry.User(userId: marker)
        event.breadcrumbs = [Breadcrumb(level: .info, category: marker)]
        event.request = request
        event.context = [
            "NSException": ["reason": marker],
            "user info": ["key": marker],
            "app": ["app_identifier": "app.ehpanda.ABCDE12345", "app_name": marker]
        ]
        return event
    }
}
