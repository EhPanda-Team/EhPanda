import AppModels
import CookieClient
import Foundation
import Synchronization
import Testing

struct CookieClientTests {
    @Test
    func preparesAllLaunchCookiesBeforeReturning() async throws {
        let client = CookieClient.testing()
        let siblingURL = try #require(GalleryHost.exhentai.cookieURLs.last)
        seedCredentials(in: client, for: .exhentai, igneous: "igneous-fixture")
        for url in [GalleryHost.exhentai.url, siblingURL] {
            client.setOrEditCookie(for: url, key: "yay", value: "stale")
        }

        await client.prepareForLaunch()

        for url in [GalleryHost.ehentai.url, GalleryHost.exhentai.url, siblingURL] {
            #expect(cookieValue(in: client, url: url, name: CookieName.memberID) == "member-fixture")
            #expect(cookieValue(in: client, url: url, name: CookieName.passHash) == "pass-fixture")
        }
        for url in [GalleryHost.exhentai.url, siblingURL] {
            #expect(cookieValue(in: client, url: url, name: "yay").isEmpty)
            #expect(cookieValue(in: client, url: url, name: CookieName.igneous) == "igneous-fixture")
        }
        for url in [GalleryHost.ehentai.url, GalleryHost.exhentai.url] {
            #expect(cookieValue(in: client, url: url, name: "nw") == "1")
        }
    }

    // A test store's launch effect awaits this maintenance before it sends its next action, and waits one second for
    // that action. The test jars run it in place, on the caller's thread: a utility queue's turn on a loaded runner
    // came after that second (`FirstLaunchGateTests`).
    @MainActor
    @Test
    func testJarsPrepareTheLaunchInPlace() async {
        for jar in [CookieClient.noop, .testing()] {
            let callsOnMain = Mutex<[Bool]>([])
            let client = CookieClient.forwarding(to: {
                callsOnMain.withLock({ $0.append(Thread.isMainThread) })
                return jar
            })

            await client.prepareForLaunch()

            let calls = callsOnMain.withLock({ $0 })
            #expect(!calls.isEmpty)
            #expect(calls.allSatisfy({ $0 }))
        }
    }

    // The first screen waits for this maintenance, and a continuation lends the waiting task's priority to no queue.
    // Run at a lower class than the launch's, it was held off a saturated CPU for a minute and the launch stayed on
    // an empty screen. Every mutation the live jar makes must therefore run at the user-initiated class.
    @Test
    func liveJarRunsTheLaunchMaintenanceAtTheLaunchPriority() async throws {
        let jar = RecordingJar()
        let client = CookieClient.live(cookieStorage: jar)
        let siblingURL = try #require(GalleryHost.exhentai.cookieURLs.last)
        for url in [GalleryHost.exhentai.url, siblingURL] {
            client.setOrEditCookie(for: url, key: "yay", value: "stale")
        }
        jar.forgetMutations()

        await client.prepareForLaunch()

        let mutations = jar.mutations()
        #expect(mutations.contains(where: { $0.kind == .delete }))
        #expect(mutations.contains(where: { $0.kind == .set }))
        for mutation in mutations {
            #expect(
                mutation.qosClass == QOS_CLASS_USER_INITIATED,
                "\(mutation.kind) of \(mutation.name) ran at QoS class \(mutation.qosClass.rawValue)"
            )
        }
    }

    @Test
    func recognizesEhentaiCredentialsWithoutExhentaiCredentials() {
        let client = CookieClient.testing()
        seedCredentials(in: client, for: .ehentai)

        #expect(client.didLogin)
    }

    @Test
    func recognizesExhentaiCredentialsWithIgneous() {
        let client = CookieClient.testing()
        seedCredentials(in: client, for: .exhentai, igneous: "igneous-fixture")

        #expect(client.didLogin)
    }

    @Test
    func rejectsExhentaiCredentialsWithMysteryIgneous() {
        let client = CookieClient.testing()
        seedCredentials(in: client, for: .exhentai, igneous: CookieName.mystery)

        #expect(client.didLogin == false)
    }

    @Test
    func rejectsExhentaiCredentialsWithoutIgneous() {
        let client = CookieClient.testing()
        seedCredentials(in: client, for: .exhentai)

        #expect(client.didLogin == false)
    }

    @Test
    func rejectsEmptyCookieStore() {
        #expect(CookieClient.testing().didLogin == false)
    }

    @Test
    func rejectsExpiredCredentials() throws {
        let storage = makeCookieStorage()
        let client = CookieClient.live(cookieStorage: storage)
        defer { client.clearAll() }
        let expiredDate = Date(timeIntervalSince1970: 1)
        storage.setCookie(try makeCookie(
            url: GalleryHost.ehentai.url,
            name: CookieName.memberID,
            value: "member-fixture",
            expiresDate: expiredDate
        ))
        storage.setCookie(try makeCookie(
            url: GalleryHost.ehentai.url,
            name: CookieName.passHash,
            value: "pass-fixture",
            expiresDate: expiredDate
        ))

        #expect(client.didLogin == false)
    }

    @Test
    func parsesCredentialResponseCookiesByHost() throws {
        let storage = makeCookieStorage()
        let client = CookieClient.live(cookieStorage: storage)
        defer { client.clearAll() }
        let response = try makeResponse(
            url: GalleryHost.ehentai.url,
            setCookie: "ipb_member_id=member-fixture; Path=/, "
                + "ipb_pass_hash=pass-fixture; Path=/, igneous=igneous-fixture; Path=/"
        )

        client.setCredentials(response: response)

        #expect(cookieValue(in: client, url: GalleryHost.ehentai.url, name: CookieName.memberID) == "member-fixture")
        #expect(cookieValue(in: client, url: GalleryHost.ehentai.url, name: CookieName.passHash) == "pass-fixture")
        #expect(cookieValue(in: client, url: GalleryHost.ehentai.url, name: CookieName.igneous).isEmpty)
        #expect(cookieValue(in: client, url: GalleryHost.exhentai.url, name: CookieName.memberID) == "member-fixture")
        #expect(cookieValue(in: client, url: GalleryHost.exhentai.url, name: CookieName.passHash) == "pass-fixture")
        #expect(cookieValue(in: client, url: GalleryHost.exhentai.url, name: CookieName.igneous) == "igneous-fixture")
    }

    @Test
    func parsesSkipServerResponseForSelectedHost() throws {
        let storage = makeCookieStorage()
        let client = CookieClient.live(cookieStorage: storage)
        defer { client.clearAll() }
        let response = try makeResponse(
            url: GalleryHost.exhentai.url,
            setCookie: "skipserver=server-fixture; Path=/s/; Secure"
        )

        client.setSkipServer(response: response, host: .exhentai)

        let skipServerURL = GalleryHost.exhentai.url.appending(path: "s/")
        let cookie = try #require(
            client.cookies(for: skipServerURL).first(where: { $0.name == CookieName.skipServer })
        )
        #expect(cookie.value == "server-fixture")
        #expect(cookie.path == "/s/")
        let ehentaiSkipServerURL = GalleryHost.ehentai.url.appending(path: "s/")
        let ehentaiCookies = client.cookies(for: ehentaiSkipServerURL)
        #expect(ehentaiCookies.contains(where: { $0.name == CookieName.skipServer }) == false)
    }

    @Test
    func editingCookiePreservesEachMatchingScopeAndAttributes() throws {
        let storage = makeCookieStorage()
        let client = CookieClient.live(cookieStorage: storage)
        defer { client.clearAll() }
        let url = GalleryHost.ehentai.url.appending(path: "s/page")
        let domain = try #require(url.host(percentEncoded: false))
        let expiry = Date(timeIntervalSinceNow: 86_400)
        for path in ["/", "/s/"] {
            storage.setCookie(try #require(HTTPCookie(properties: [
                .domain: domain,
                .path: path,
                .name: CookieName.memberID,
                .value: "old-member",
                .expires: expiry,
                .secure: "TRUE"
            ])))
        }
        client.setOrEditCookie(for: url, key: CookieName.passHash, value: "unchanged-pass")
        let originals = client.cookies(for: url).filter({ $0.name == CookieName.memberID })

        client.editCookie(for: url, key: CookieName.memberID, value: "new-member")

        let edited = client.cookies(for: url).filter({ $0.name == CookieName.memberID })
        #expect(Set(edited.map(\.path)) == ["/", "/s/"])
        for cookie in edited {
            let original = try #require(originals.first(where: { $0.path == cookie.path }))
            #expect(cookie.value == "new-member")
            #expect(cookie.domain == domain)
            #expect(cookie.expiresDate == original.expiresDate)
            #expect(cookie.isSecure)
        }
        #expect(cookieValue(in: client, url: url, name: CookieName.passHash) == "unchanged-pass")
    }

    @Test
    func syncsExhentaiCookiesWithoutClobberingSourceHost() throws {
        let client = CookieClient.testing()
        let sourceURL = GalleryHost.exhentai.url
        let siblingURL = try #require(GalleryHost.exhentai.cookieURLs.last)
        seedCredentials(in: client, for: .exhentai, igneous: "source-igneous")
        client.setOrEditCookie(for: siblingURL, key: CookieName.memberID, value: "sibling-member")
        client.setOrEditCookie(for: siblingURL, key: CookieName.passHash, value: "sibling-pass")
        client.setOrEditCookie(for: siblingURL, key: CookieName.igneous, value: "sibling-igneous")

        client.syncExCookies()

        #expect(cookieValue(in: client, url: sourceURL, name: CookieName.memberID) == "member-fixture")
        #expect(cookieValue(in: client, url: sourceURL, name: CookieName.passHash) == "pass-fixture")
        #expect(cookieValue(in: client, url: sourceURL, name: CookieName.igneous) == "source-igneous")
        #expect(cookieValue(in: client, url: siblingURL, name: CookieName.memberID) == "member-fixture")
        #expect(cookieValue(in: client, url: siblingURL, name: CookieName.passHash) == "pass-fixture")
        #expect(cookieValue(in: client, url: siblingURL, name: CookieName.igneous) == "source-igneous")
    }

    @Test
    func backfillsCredentialsInEitherDirection() {
        let ehentaiSource = CookieClient.testing()
        seedCredentials(in: ehentaiSource, for: .ehentai)

        ehentaiSource.fulfillAnotherHostField()

        #expect(cookieValue(
            in: ehentaiSource,
            url: GalleryHost.exhentai.url,
            name: CookieName.memberID
        ) == "member-fixture")
        #expect(cookieValue(
            in: ehentaiSource,
            url: GalleryHost.exhentai.url,
            name: CookieName.passHash
        ) == "pass-fixture")

        let exhentaiSource = CookieClient.testing()
        seedCredentials(in: exhentaiSource, for: .exhentai)

        exhentaiSource.fulfillAnotherHostField()

        #expect(cookieValue(
            in: exhentaiSource,
            url: GalleryHost.ehentai.url,
            name: CookieName.memberID
        ) == "member-fixture")
        #expect(cookieValue(
            in: exhentaiSource,
            url: GalleryHost.ehentai.url,
            name: CookieName.passHash
        ) == "pass-fixture")
    }

    @Test
    func testingClientStreamsElementOnMutation() async {
        let client = CookieClient.testing()
        var iterator = client.cookiesDidChange().makeAsyncIterator()

        seedCredentials(in: client, for: .ehentai)

        #expect(await iterator.next() != nil)
    }

    @Test
    func liveClientStreamsElementOnCookieChange() async {
        let storage = makeCookieStorage()
        let client = CookieClient.live(cookieStorage: storage)
        defer { client.clearAll() }
        let stream = client.cookiesDidChange()

        // The stream's notification observer registers asynchronously, so keep mutating until an
        // element lands; the mutator doubles as the timeout so a regression fails instead of hanging.
        let received = await withTaskGroup(of: Bool.self) { group in
            group.addTask {
                await stream.first(where: { _ in true }) != nil
            }
            group.addTask {
                for attempt in 0..<200 {
                    client.setOrEditCookie(
                        for: GalleryHost.ehentai.url,
                        key: CookieName.memberID,
                        value: "member-\(attempt)"
                    )
                    do {
                        try await Task.sleep(for: .milliseconds(10))
                    } catch {
                        // Cancellation is the designed exit: the sibling task cancels the group as
                        // soon as an element lands, so stop mutating rather than unwind.
                        return false
                    }
                }
                return false
            }
            let first = await group.next() ?? false
            group.cancelAll()
            return first
        }

        #expect(received)
    }

    @Test
    func sessionCookiesAreOnlyThoseOfTheRequestedHost() throws {
        let storage = makeCookieStorage()
        let client = CookieClient.live(cookieStorage: storage)
        defer { client.clearAll() }
        let expiry = Date(timeIntervalSinceNow: 86_400)
        let siblingURL = try #require(GalleryHost.exhentai.cookieURLs.last)
        for (url, value) in [
            (GalleryHost.ehentai.url, "eh-member"),
            (GalleryHost.exhentai.url, "ex-member"),
            (siblingURL, "sibling-member")
        ] {
            storage.setCookie(try makeCookie(
                url: url, name: CookieName.memberID, value: value, expiresDate: expiry
            ))
        }
        storage.setCookie(try makeCookie(
            url: GalleryHost.exhentai.url, name: CookieName.igneous, value: "ex-igneous", expiresDate: expiry
        ))
        storage.setCookie(try makeCookie(
            url: GalleryHost.ehentai.url, name: CookieName.passHash, value: "eh-pass", expiresDate: expiry
        ))
        let reportURL = try #require(URL(string: "https://e-hentai.org/g/3103480/0000000000/?report=select"))

        let cookies = client.sessionCookies(for: reportURL)

        #expect(Set(cookies.map(\.value)) == ["eh-member", "eh-pass"])
        let domains = Set(cookies.map({ $0.domain.trimmingCharacters(in: CharacterSet(charactersIn: ".")) }))
        #expect(domains == ["e-hentai.org"])
    }

    @Test
    func sessionCookiesReadWithoutWriting() throws {
        let storage = makeCookieStorage()
        let client = CookieClient.live(cookieStorage: storage)
        defer { client.clearAll() }
        storage.setCookie(try makeCookie(
            url: GalleryHost.exhentai.url,
            name: CookieName.memberID,
            value: "ex-member",
            expiresDate: Date(timeIntervalSinceNow: 86_400)
        ))
        let before = Set((storage.cookies ?? []).map(\.name))

        let cookies = client.sessionCookies(for: GalleryHost.exhentai.url)

        #expect(cookies.map(\.value) == ["ex-member"])
        #expect(Set((storage.cookies ?? []).map(\.name)) == before)
        #expect(client.sessionCookies(for: GalleryHost.ehentai.url).isEmpty)
    }

    @Test
    func theNoopClientHasNoSessionCookies() {
        #expect(CookieClient.noop.sessionCookies(for: GalleryHost.ehentai.url).isEmpty)
    }

    @Test
    func theTestingClientReadsCookiesAsTheLiveClientDoes() {
        // Account draws a cookie's text from `getCookie`: the testing jar the snapshot scenarios use must give an
        // absent cookie the live client's "None", not an empty string.
        let storage = makeCookieStorage()
        let live = CookieClient.live(cookieStorage: storage)
        defer { live.clearAll() }
        let testing = CookieClient.testing()
        let url = GalleryHost.exhentai.url
        for client in [live, testing] {
            client.setOrEditCookie(for: url, key: CookieName.memberID, value: "member-fixture")
            client.setOrEditCookie(for: url, key: CookieName.igneous, value: CookieName.mystery)
        }

        for key in [CookieName.memberID, CookieName.igneous, CookieName.passHash] {
            let expected = live.getCookie(url, key)
            let actual = testing.getCookie(url, key)
            #expect(actual.rawValue == expected.rawValue, "\(key)")
            #expect(actual.localizedString == expected.localizedString, "\(key)")
        }
        let absent = testing.getCookie(url, CookieName.passHash)
        #expect(absent.rawValue.isEmpty)
        #expect(!absent.localizedString.isEmpty)
        #expect(testing.getCookie(url, CookieName.igneous).isInvalid)
        #expect(!testing.getCookie(url, CookieName.memberID).isInvalid)
    }

    @Test
    func importsAutomationCredentialsAcrossCookieHosts() throws {
        let client = CookieClient.testing()
        let ehentaiURL = GalleryHost.ehentai.url
        let exhentaiURL = GalleryHost.exhentai.url
        let siblingURL = try #require(GalleryHost.exhentai.cookieURLs.last)

        client.importAutomationCookies(
            memberID: "member-fixture",
            passHash: "pass-fixture",
            igneous: "igneous-fixture"
        )

        for url in [ehentaiURL, exhentaiURL, siblingURL] {
            #expect(cookieValue(in: client, url: url, name: CookieName.memberID) == "member-fixture")
            #expect(cookieValue(in: client, url: url, name: CookieName.passHash) == "pass-fixture")
        }
        #expect(cookieValue(in: client, url: ehentaiURL, name: CookieName.igneous).isEmpty)
        #expect(cookieValue(in: client, url: exhentaiURL, name: CookieName.igneous) == "igneous-fixture")
        #expect(cookieValue(in: client, url: siblingURL, name: CookieName.igneous) == "igneous-fixture")
    }

    @Test
    func forwardingClientReadsTheCurrentClientAtEveryCall() async throws {
        let signedOut = CookieClient.testing()
        let signedIn = CookieClient.testing()
        seedCredentials(in: signedIn, for: .ehentai)
        let current = Mutex(signedOut)
        let forwarding = CookieClient.forwarding(to: { current.withLock({ $0 }) })
        #expect(!forwarding.didLogin)

        // The change stream is the current client's at the moment it is asked for.
        current.withLock({ $0 = signedIn })
        #expect(forwarding.didLogin)
        var changes = forwarding.cookiesDidChange().makeAsyncIterator()
        signedIn.setOrEditCookie(for: GalleryHost.ehentai.url, key: CookieName.skipServer, value: "1")
        #expect(await changes.next() != nil)

        // Writes and reads land in the current client, not the one that was current before.
        forwarding.setOrEditCookie(for: GalleryHost.ehentai.url, key: "forwarded", value: "value")
        #expect(cookieValue(in: signedIn, url: GalleryHost.ehentai.url, name: "forwarded") == "value")
        #expect(cookieValue(in: signedOut, url: GalleryHost.ehentai.url, name: "forwarded").isEmpty)
        #expect(cookieValue(in: forwarding, url: GalleryHost.ehentai.url, name: "forwarded") == "value")
        forwarding.clearAll()
        #expect(!signedIn.didLogin)
        #expect(!forwarding.didLogin)
    }
}

private enum CookieName {
    static let igneous = "igneous"
    static let memberID = "ipb_member_id"
    static let mystery = "mystery"
    static let passHash = "ipb_pass_hash"
    static let skipServer = "skipserver"
}

private func makeCookieStorage() -> HTTPCookieStorage {
    HTTPCookieStorage.sharedCookieStorage(
        forGroupContainerIdentifier: "CookieClientTests-\(UUID().uuidString)"
    )
}

private func seedCredentials(
    in client: CookieClient,
    for host: GalleryHost,
    igneous: String? = nil
) {
    client.setOrEditCookie(for: host.url, key: CookieName.memberID, value: "member-fixture")
    client.setOrEditCookie(for: host.url, key: CookieName.passHash, value: "pass-fixture")
    if let igneous {
        client.setOrEditCookie(for: host.url, key: CookieName.igneous, value: igneous)
    }
}

private func cookieValue(in client: CookieClient, url: URL, name: String) -> String {
    client.cookies(for: url).first(where: { $0.name == name })?.value ?? ""
}

private func makeCookie(
    url: URL,
    name: String,
    value: String,
    expiresDate: Date
) throws -> HTTPCookie {
    let domain = try #require(url.host(percentEncoded: false))
    return try #require(HTTPCookie(properties: [
        .domain: domain,
        .path: "/",
        .name: name,
        .value: value,
        .expires: expiresDate
    ]))
}

private func makeResponse(url: URL, setCookie: String) throws -> HTTPURLResponse {
    try #require(HTTPURLResponse(
        url: url,
        statusCode: 200,
        httpVersion: "HTTP/1.1",
        headerFields: ["Set-Cookie": setCookie]
    ))
}

private enum MutationKind: Sendable {
    case set, delete
}

private struct RecordedMutation: Sendable {
    let kind: MutationKind
    let name: String
    let qosClass: qos_class_t
}

/// An in-memory cookie store that records the quality-of-service class each mutation runs at.
///
/// Domains match by host or parent domain, which is all the launch maintenance needs.
private final class RecordingJar: CookieStore {
    private struct State {
        var cookies = [HTTPCookie]()
        var mutations = [RecordedMutation]()
    }

    private let state = Mutex(State())

    var cookies: [HTTPCookie]? {
        state.withLock({ $0.cookies })
    }

    func cookies(for url: URL) -> [HTTPCookie]? {
        guard let host = url.host(percentEncoded: false) else { return [] }
        return state.withLock({ state in
            state.cookies.filter({ cookie in
                let domain = cookie.domain.hasPrefix(".") ? String(cookie.domain.dropFirst()) : cookie.domain
                return host == domain || host.hasSuffix("." + domain)
            })
        })
    }

    func setCookie(_ cookie: HTTPCookie) {
        let qosClass = qos_class_self()
        state.withLock({ state in
            state.cookies.removeAll(where: { Self.isSame($0, cookie) })
            state.cookies.append(cookie)
            state.mutations.append(.init(kind: .set, name: cookie.name, qosClass: qosClass))
        })
    }

    func deleteCookie(_ cookie: HTTPCookie) {
        let qosClass = qos_class_self()
        state.withLock({ state in
            state.cookies.removeAll(where: { Self.isSame($0, cookie) })
            state.mutations.append(.init(kind: .delete, name: cookie.name, qosClass: qosClass))
        })
    }

    func mutations() -> [RecordedMutation] {
        state.withLock({ $0.mutations })
    }

    func forgetMutations() {
        state.withLock({ $0.mutations.removeAll() })
    }

    private static func isSame(_ lhs: HTTPCookie, _ rhs: HTTPCookie) -> Bool {
        lhs.name == rhs.name && lhs.domain == rhs.domain && lhs.path == rhs.path
    }
}
