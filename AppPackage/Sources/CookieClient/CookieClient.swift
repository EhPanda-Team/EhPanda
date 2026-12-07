public import AppModels
import AppTools
public import ComposableArchitecture
import Dispatch
public import Foundation
#if DEBUG
import Synchronization
#endif

/// What the live client needs from a cookie store: the four members of `HTTPCookieStorage` it reads and writes.
///
/// `HTTPCookieStorage` conforms, and is what the app uses. The protocol is the seam for a test to hand the live
/// client a store that records where its mutations run. A store other than `HTTPCookieStorage` never posts
/// `NSHTTPCookieManagerCookiesChanged`, so the live client's `cookiesDidChange` stream yields nothing for it.
public protocol CookieStore: AnyObject, Sendable {
    var cookies: [HTTPCookie]? { get }
    func cookies(for URL: URL) -> [HTTPCookie]?
    func setCookie(_ cookie: HTTPCookie)
    func deleteCookie(_ cookie: HTTPCookie)
}

extension HTTPCookieStorage: CookieStore {}

public struct CookieClient: Sendable {
    public let clearAll: @Sendable () -> Void
    /// One element per cookie-jar mutation notification; consumers re-read the jar on each.
    /// A `var` (like `DownloadClient.observeDownloads`) so tests can substitute a hand-driven
    /// stream and exercise subscriptions deterministically.
    public var cookiesDidChange: @Sendable () -> AsyncStream<Void>
    public let getCookie: @Sendable (URL, String) -> CookieValue
    private let cookiesForURL: @Sendable (URL) -> [HTTPCookie]
    private let removeCookie: @Sendable (URL, String) -> Void
    private let checkExistence: @Sendable (URL, String) -> Bool
    private let initializeCookie: @Sendable (HTTPCookie, String) -> HTTPCookie
    private let storeCookie: @Sendable (HTTPCookie) -> Void
    private let setCookieValue: @Sendable (URL, String, String, String, TimeInterval, Bool) -> Void
    /// Where `prepareForLaunch()` runs its maintenance: it hands the work over and returns once the work is done.
    /// The live jar's synchronous mutations can wait on CFNetwork persistence, so the live client runs it on a
    /// user-initiated queue, the class of the launch that waits for it. The no-op, preview and testing jars never
    /// wait, so they run it in place, and a test store's launch effect then depends on no queue the test does not
    /// control.
    private let runLaunchMaintenance: @Sendable (@escaping @Sendable () -> Void) async -> Void
}

extension CookieClient {
    public static let live: Self = live(cookieStorage: HTTPCookieStorage.shared)

    public static func live(cookieStorage: some CookieStore) -> Self {
        .init(
            clearAll: {
                if let historyCookies = cookieStorage.cookies {
                    historyCookies.forEach {
                        cookieStorage.deleteCookie($0)
                    }
                }
            },
            cookiesDidChange: {
                AsyncStream { continuation in
                    let task = Task {
                        let notifications = NotificationCenter.default.notifications(
                            named: .NSHTTPCookieManagerCookiesChanged, object: cookieStorage
                        )
                        for await _ in notifications {
                            continuation.yield(())
                        }
                        continuation.finish()
                    }
                    continuation.onTermination = { _ in task.cancel() }
                }
            },
            getCookie: { url, key in
                var value = CookieValue(
                    rawValue: "", localizedString: String(localized: .cookieValueNone)
                )
                guard let cookies = cookieStorage.cookies(for: url), !cookies.isEmpty else { return value }

                cookies.forEach { cookie in
                    guard cookie.name == key && !cookie.value.isEmpty else { return }
                    if let expiresDate = cookie.expiresDate,
                       expiresDate <= .now {
                        value = CookieValue(
                            rawValue: "",
                            localizedString: String(localized: .cookieValueExpired)
                        )
                        return
                    }
                    guard cookie.value != Defaults.Cookie.mystery else {
                        value = CookieValue(
                            rawValue: cookie.value, localizedString:
                                String(localized: .cookieValueMystery)
                        )
                        return
                    }
                    value = CookieValue(rawValue: cookie.value, localizedString: "")
                }

                return value
            },
            cookiesForURL: { url in
                cookieStorage.cookies(for: url) ?? []
            },
            removeCookie: { url, key in
                if let cookies = cookieStorage.cookies(for: url) {
                    cookies.forEach { cookie in
                        guard cookie.name == key else { return }
                        cookieStorage.deleteCookie(cookie)
                    }
                }
            },
            checkExistence: { url, key in
                if let cookies = cookieStorage.cookies(for: url) {
                    var existence: HTTPCookie?
                    cookies.forEach { cookie in
                        guard cookie.name == key else { return }
                        existence = cookie
                    }
                    return existence != nil
                } else {
                    return false
                }
            },
            initializeCookie: { cookie, value in
                var properties = cookie.properties
                properties?[.value] = value
                return HTTPCookie(properties: properties ?? [:]) ?? HTTPCookie()
            },
            storeCookie: { cookie in
                cookieStorage.setCookie(cookie)
            },
            setCookieValue: { url, key, value, path, expiresTime, sessionOnly in
                let properties: [HTTPCookiePropertyKey: Any] = [
                    .path: path, .name: key, .value: value,
                    .originURL: url
                ]
                var mutableProperties = properties
                if let host = url.host(percentEncoded: false) {
                    mutableProperties[.domain] = host
                }
                if sessionOnly {
                    mutableProperties[.discard] = "TRUE"
                } else {
                    mutableProperties[.expires] = Date(timeIntervalSinceNow: expiresTime)
                }
                if let cookie = HTTPCookie(properties: mutableProperties) {
                    cookieStorage.setCookie(cookie)
                }
            },
            runLaunchMaintenance: { work in
                // Foundation's synchronous cookie mutations can wait on CFNetwork persistence.
                // Keep this maintenance off both the main actor and Swift's cooperative executor.
                // The settings load, and with it the first screen and any launch route, waits for this work, and
                // a continuation lends the waiting task's priority to no queue. On a saturated CPU a lower class
                // than the waiter's can be held off the CPU for a minute, and the launch stays on its first, empty
                // screen.
                await withCheckedContinuation { continuation in
                    DispatchQueue.global(qos: .userInitiated).async {
                        work()
                        continuation.resume()
                    }
                }
            }
        )
    }
}

// MARK: Foundation
extension CookieClient {
    public func prepareForLaunch() async {
        await runLaunchMaintenance { [self] in
            removeYay()
            syncExCookies()
            ignoreOffensive()
            fulfillAnotherHostField()
        }
    }

    public func importAutomationCookies(memberID: String, passHash: String, igneous: String?) {
        let urls = [Defaults.URL.ehentai, Defaults.URL.exhentai, Defaults.URL.sexhentai]
        let authKeys = [Defaults.Cookie.ipbMemberId, Defaults.Cookie.ipbPassHash]

        urls.forEach { url in
            authKeys.forEach { key in
                removeCookie(url, key)
            }
        }
        [Defaults.URL.exhentai, Defaults.URL.sexhentai].forEach { url in
            removeCookie(url, Defaults.Cookie.igneous)
        }

        urls.forEach { url in
            setCookie(
                for: url,
                key: Defaults.Cookie.ipbMemberId,
                value: memberID,
                sessionOnly: true
            )
            setCookie(
                for: url,
                key: Defaults.Cookie.ipbPassHash,
                value: passHash,
                sessionOnly: true
            )
        }

        if let igneous, !igneous.isEmpty {
            [Defaults.URL.exhentai, Defaults.URL.sexhentai].forEach { url in
                setCookie(
                    for: url,
                    key: Defaults.Cookie.igneous,
                    value: igneous,
                    sessionOnly: true
                )
            }
        }

        ignoreOffensive()
        fulfillAnotherHostField()
    }

    private func setCookie(
        for url: URL, key: String, value: String, path: String = "/",
        expiresTime: TimeInterval = .oneYear,
        sessionOnly: Bool = false
    ) {
        setCookieValue(url, key, value, path, expiresTime, sessionOnly)
    }
    public func editCookie(for url: URL, key: String, value: String) {
        cookiesForURL(url).forEach { cookie in
            guard cookie.name == key else { return }
            // Storage replaces cookies by name, domain and path. Deleting first blocks in
            // CFNetwork and discards other matching scopes before they can be updated.
            storeCookie(initializeCookie(cookie, value))
        }
    }
    public func setOrEditCookie(for url: URL, key: String, value: String) {
        if checkExistence(url, key) {
            editCookie(for: url, key: key, value: value)
        } else {
            setCookie(for: url, key: key, value: value)
        }
    }
    public func cookies(for url: URL) -> [HTTPCookie] {
        cookiesForURL(url)
    }
    /// The app's session for `url`: the cookies the store would send to that URL's host, and only those, unexpired.
    ///
    /// Read-only. The comment report sheet seeds its private web view with them, so the page is signed in exactly
    /// when the app is, and no other site's cookies reach it (research §5.2, A-5; T-18-11). `HTTPCookieStorage`
    /// matches the host, path and secure flag, the way it does for the app's own requests.
    public func sessionCookies(for url: URL) -> [HTTPCookie] {
        let now = Date.now
        return cookiesForURL(url).filter({ cookie in
            cookie.expiresDate.map({ $0 > now }) ?? true
        })
    }
}

// MARK: Accessor
extension CookieClient {
    public var didLogin: Bool {
        let ehHasAuth = !getCookie(Defaults.URL.ehentai, Defaults.Cookie.ipbMemberId).rawValue.isEmpty
            && !getCookie(Defaults.URL.ehentai, Defaults.Cookie.ipbPassHash).rawValue.isEmpty
        let exIgneous = getCookie(Defaults.URL.exhentai, Defaults.Cookie.igneous).rawValue
        let exHasAuth = !getCookie(Defaults.URL.exhentai, Defaults.Cookie.ipbMemberId).rawValue.isEmpty
            && !getCookie(Defaults.URL.exhentai, Defaults.Cookie.ipbPassHash).rawValue.isEmpty
            && !exIgneous.isEmpty
            && exIgneous != Defaults.Cookie.mystery
        return ehHasAuth || exHasAuth
    }
    public func apiuid(host: GalleryHost) -> String {
        getCookie(host.url, Defaults.Cookie.ipbMemberId).rawValue
    }
    public var isSameAccount: Bool {
        let ehUID = getCookie(Defaults.URL.ehentai, Defaults.Cookie.ipbMemberId).rawValue
        let exUID = getCookie(Defaults.URL.exhentai, Defaults.Cookie.ipbMemberId).rawValue
        if !ehUID.isEmpty && !exUID.isEmpty { return ehUID == exUID } else { return false }
    }
    public var shouldFetchIgneous: Bool {
        let url = Defaults.URL.exhentai
        return !getCookie(url, Defaults.Cookie.ipbMemberId).rawValue.isEmpty
            && !getCookie(url, Defaults.Cookie.ipbPassHash).rawValue.isEmpty
            && getCookie(url, Defaults.Cookie.igneous).rawValue.isEmpty
    }
    public func removeYay() {
        removeCookie(Defaults.URL.exhentai, Defaults.Cookie.yay)
        removeCookie(Defaults.URL.sexhentai, Defaults.Cookie.yay)
    }
    public func syncExCookies() {
        let cookies = [
            Defaults.Cookie.ipbMemberId,
            Defaults.Cookie.ipbPassHash,
            Defaults.Cookie.igneous
        ]
        for cookie in cookies {
            setOrEditCookie(
                for: Defaults.URL.sexhentai,
                key: cookie,
                value: getCookie(Defaults.URL.exhentai, cookie).rawValue
            )
        }
    }
    public func ignoreOffensive() {
        setOrEditCookie(for: Defaults.URL.ehentai, key: Defaults.Cookie.ignoreOffensive, value: "1")
        setOrEditCookie(for: Defaults.URL.exhentai, key: Defaults.Cookie.ignoreOffensive, value: "1")
    }
    public func fulfillAnotherHostField() {
        let ehURL = Defaults.URL.ehentai
        let exURL = Defaults.URL.exhentai
        let memberIdKey = Defaults.Cookie.ipbMemberId
        let passHashKey = Defaults.Cookie.ipbPassHash
        let ehMemberId = getCookie(ehURL, memberIdKey).rawValue
        let ehPassHash = getCookie(ehURL, passHashKey).rawValue
        let exMemberId = getCookie(exURL, memberIdKey).rawValue
        let exPassHash = getCookie(exURL, passHashKey).rawValue

        if !ehMemberId.isEmpty && !ehPassHash.isEmpty && (exMemberId.isEmpty || exPassHash.isEmpty) {
            setOrEditCookie(for: exURL, key: memberIdKey, value: ehMemberId)
            setOrEditCookie(for: exURL, key: passHashKey, value: ehPassHash)
        } else if !exMemberId.isEmpty && !exPassHash.isEmpty && (ehMemberId.isEmpty || ehPassHash.isEmpty) {
            setOrEditCookie(for: ehURL, key: memberIdKey, value: exMemberId)
            setOrEditCookie(for: ehURL, key: passHashKey, value: exPassHash)
        }
    }
    public func loadCookiesState(host: GalleryHost) -> CookiesState {
        let igneousKey = Defaults.Cookie.igneous
        let memberIDKey = Defaults.Cookie.ipbMemberId
        let passHashKey = Defaults.Cookie.ipbPassHash
        let igneous = getCookie(host.url, igneousKey)
        let memberID = getCookie(host.url, memberIDKey)
        let passHash = getCookie(host.url, passHashKey)
        return .init(
            host: host,
            igneous: .init(key: igneousKey, value: igneous, editingText: igneous.rawValue),
            memberID: .init(key: memberIDKey, value: memberID, editingText: memberID.rawValue),
            passHash: .init(key: passHashKey, value: passHash, editingText: passHash.rawValue)
        )
    }
    public func getCookiesDescription(host: GalleryHost) -> String {
        var dictionary = [String: String]()
        [Defaults.Cookie.igneous, Defaults.Cookie.ipbMemberId, Defaults.Cookie.ipbPassHash].forEach { key in
            let cookieValue = getCookie(host.url, key)
            if !cookieValue.rawValue.isEmpty {
                dictionary[key] = cookieValue.rawValue
            }
        }
        return dictionary.description
    }
}

// MARK: SetCookies
extension CookieClient {
    public func setCookies(state: CookiesState, trimsSpaces: Bool = true) {
        for subState in state.allCases {
            for cookie in state.host.cookieURLs {
                setOrEditCookie(
                    for: cookie,
                    key: subState.key,
                    value: trimsSpaces
                        ? subState.editingText .trimmingCharacters(in: .whitespaces) : subState.editingText
                )
            }
        }

    }
    public func setCredentials(response: HTTPURLResponse) {
        guard let setString = response.allHeaderFields["Set-Cookie"] as? String else { return }
        setString.components(separatedBy: ", ")
            .flatMap { $0.components(separatedBy: "; ") }
            .forEach { value in
                [Defaults.URL.ehentai, Defaults.URL.exhentai].forEach { url in
                    [
                        Defaults.Cookie.ipbMemberId,
                        Defaults.Cookie.ipbPassHash,
                        Defaults.Cookie.igneous
                    ].forEach { key in
                        guard !(url == Defaults.URL.ehentai && key == Defaults.Cookie.igneous),
                              let range = value.range(of: "\(key)=") else { return }
                        setCookie(for: url, key: key, value: String(value[range.upperBound...]))
                    }
                }
            }
    }
    public func setSkipServer(response: HTTPURLResponse, host: GalleryHost) {
        guard let setString = response.allHeaderFields["Set-Cookie"] as? String else { return }
        setString.components(separatedBy: ", ")
            .flatMap { $0.components(separatedBy: "; ") }
            .forEach { value in
                let key = Defaults.Cookie.skipServer
                if let range = value.range(of: "\(key)=") {
                    setCookie(
                        for: host.url, key: key,
                        value: String(value[range.upperBound...]), path: "/s/"
                    )
                }
            }
    }
}

// MARK: API
public enum CookieClientKey: DependencyKey {
    public static let liveValue = CookieClient.live
    public static let previewValue = CookieClient.noop
    public static let testValue = CookieClient.unimplemented
}

extension DependencyValues {
    public var cookieClient: CookieClient {
        get { self[CookieClientKey.self] }
        set { self[CookieClientKey.self] = newValue }
    }
}

// MARK: Test
extension CookieClient {
    public static let noop: Self = .init(
        clearAll: {},
        cookiesDidChange: { .finished },
        getCookie: { _, _ in .empty },
        cookiesForURL: { _ in [] },
        removeCookie: { _, _ in },
        checkExistence: { _, _ in false },
        initializeCookie: { _, _ in .init() },
        storeCookie: { _ in },
        setCookieValue: { _, _, _, _, _, _ in },
        runLaunchMaintenance: { work in work() }
    )

    /// A signed-in stand-in for previews: every cookie reads back non-empty, so `didLogin` is `true`
    /// and login-gated screens (Favorites, Watched) show their real content instead of `NotLoginView`.
    public static let previewLoggedIn: Self = .init(
        clearAll: {},
        cookiesDidChange: { .finished },
        getCookie: { _, _ in .init(rawValue: "preview", localizedString: "preview") },
        cookiesForURL: { _ in [] },
        removeCookie: { _, _ in },
        checkExistence: { _, _ in true },
        initializeCookie: { _, _ in .init() },
        storeCookie: { _ in },
        setCookieValue: { _, _, _, _, _, _ in },
        runLaunchMaintenance: { work in work() }
    )

    public static func placeholder<Result>() -> Result { fatalError() }

    public static let unimplemented: Self = .init(
        clearAll: IssueReporting.unimplemented(placeholder: placeholder()),
        // A returnable placeholder, not `placeholder()`: merely instantiating a view that holds
        // `@SharedReader(.didLogin)` subscribes to this stream, which must not crash a test.
        cookiesDidChange: IssueReporting.unimplemented(placeholder: .finished),
        getCookie: IssueReporting.unimplemented(placeholder: placeholder()),
        cookiesForURL: IssueReporting.unimplemented(placeholder: placeholder()),
        removeCookie: IssueReporting.unimplemented(placeholder: placeholder()),
        checkExistence: IssueReporting.unimplemented(placeholder: placeholder()),
        initializeCookie: IssueReporting.unimplemented(placeholder: placeholder()),
        storeCookie: IssueReporting.unimplemented(placeholder: placeholder()),
        setCookieValue: IssueReporting.unimplemented(placeholder: placeholder()),
        // In place: the maintenance reports each unimplemented endpoint it reaches, as it did before.
        runLaunchMaintenance: { work in work() }
    )
}

#if DEBUG
private struct CookieClientTestingCookie: Sendable {
    public var domain: String
    public var path: String
    public var name: String
    public var value: String
    public var expiresDate: Date?
    public var isSessionOnly: Bool

    public func matches(url: URL, key: String? = nil) -> Bool {
        guard let host = url.host(percentEncoded: false)?.lowercased() else { return false }
        // Host-exact: the store only ever holds concrete-host cookies (never a wildcard `.domain`
        // one), so a subdomain query such as `s.exhentai.org` must NOT match an `exhentai.org`
        // cookie. A suffix match let a `syncExCookies` write to one host collaterally delete a
        // sibling host's login cookies (via `editCookie`'s remove-all-matching), nondeterministically.
        let normalizedDomain = domain.lowercased()
            .trimmingCharacters(in: CharacterSet(charactersIn: "."))
        let domainMatches = host == normalizedDomain
        let keyMatches = key.map({ name == $0 }) ?? true
        return domainMatches && keyMatches
    }

    public func httpCookie() -> HTTPCookie? {
        var properties: [HTTPCookiePropertyKey: Any] = [
            .domain: domain,
            .path: path,
            .name: name,
            .value: value
        ]
        if isSessionOnly {
            properties[.discard] = "TRUE"
        } else if let expiresDate {
            properties[.expires] = expiresDate
        }
        return HTTPCookie(properties: properties)
    }
}

private final class CookieClientTestingStore: Sendable {
    private let cookies: Mutex<[String: CookieClientTestingCookie]>
    private let subscribers = Mutex<[UUID: AsyncStream<Void>.Continuation]>([:])

    public init(cookies: [String: CookieClientTestingCookie]) {
        self.cookies = Mutex(cookies)
    }

    public func stream() -> AsyncStream<Void> {
        AsyncStream { continuation in
            let id = UUID()
            subscribers.withLock({ $0[id] = continuation })
            continuation.onTermination = { _ in
                self.removeSubscriber(id: id)
            }
        }
    }

    private func removeSubscriber(id: UUID) {
        subscribers.withLock({ _ = $0.removeValue(forKey: id) })
    }

    /// Mirrors the live client's jar-change notifications: one element per store mutation, where
    /// the live jar posts one per HTTPCookie mutation instead. Consumers only treat elements as
    /// "re-read the jar", so the granularity difference is inconsequential.
    private func notify() {
        subscribers.withLock { subscribers in
            subscribers.values.forEach({ $0.yield(()) })
        }
    }

    public func value(for url: URL, key: String) -> String {
        cookie(for: url, key: key)?.value ?? ""
    }

    public func setValue(
        _ value: String,
        for url: URL,
        key: String,
        path: String = "/",
        expiresTime: TimeInterval = .oneYear,
        sessionOnly: Bool = false
    ) {
        guard let domain = url.host(percentEncoded: false) else { return }
        let cookie = CookieClientTestingCookie(
            domain: domain,
            path: path,
            name: key,
            value: value,
            expiresDate: sessionOnly ? nil : Date(timeIntervalSinceNow: expiresTime),
            isSessionOnly: sessionOnly
        )
        cookies.withLock({ $0[storageKey(domain: domain, key: key)] = cookie })
        notify()
    }

    public func removeValue(for url: URL, key: String) {
        cookies.withLock { storage in
            storage = storage.filter({ !$0.value.matches(url: url, key: key) })
        }
        notify()
    }

    public func containsValue(for url: URL, key: String) -> Bool {
        cookie(for: url, key: key) != nil
    }

    public func cookies(for url: URL) -> [HTTPCookie] {
        cookies.withLock { storage in
            storage.values
                .filter({ $0.matches(url: url) })
                .compactMap({ $0.httpCookie() })
        }
    }

    public func store(_ cookie: HTTPCookie) {
        let testingCookie = CookieClientTestingCookie(
            domain: cookie.domain,
            path: cookie.path,
            name: cookie.name,
            value: cookie.value,
            expiresDate: cookie.expiresDate,
            isSessionOnly: cookie.isSessionOnly
        )
        cookies.withLock {
            $0[storageKey(domain: cookie.domain, key: cookie.name)] = testingCookie
        }
        notify()
    }

    public func removeAll() {
        cookies.withLock({ $0.removeAll() })
        notify()
    }

    fileprivate func cookie(for url: URL, key: String) -> CookieClientTestingCookie? {
        cookies.withLock { storage in
            storage.values.first(where: { $0.matches(url: url, key: key) })
        }
    }

    private func storageKey(domain: String, key: String) -> String {
        "\(domain.lowercased())|\(key)"
    }
}

extension CookieClient {
    public static func testing(
        memberID: String = "",
        passHash: String = "",
        igneous: String? = nil
    ) -> Self {
        let store = CookieClientTestingStore(cookies: [:])
        for url in [Defaults.URL.ehentai, Defaults.URL.exhentai, Defaults.URL.sexhentai] {
            if !memberID.isEmpty {
                store.setValue(memberID, for: url, key: Defaults.Cookie.ipbMemberId)
            }
            if !passHash.isEmpty {
                store.setValue(passHash, for: url, key: Defaults.Cookie.ipbPassHash)
            }
        }
        if let igneous, !igneous.isEmpty {
            for url in [Defaults.URL.exhentai, Defaults.URL.sexhentai] {
                store.setValue(igneous, for: url, key: Defaults.Cookie.igneous)
            }
        }

        return .init(
            clearAll: {
                store.removeAll()
            },
            cookiesDidChange: {
                store.stream()
            },
            getCookie: { url, key in
                // As the live jar reads it: a missing or empty cookie reads as none, an expired one as expired,
                // and the placeholder the site sets in place of a cookie it withholds is shown as such and marked
                // invalid; any other value is the cookie itself.
                guard let cookie = store.cookie(for: url, key: key), !cookie.value.isEmpty else {
                    return .init(rawValue: "", localizedString: String(localized: .cookieValueNone))
                }
                if let expiresDate = cookie.expiresDate, expiresDate <= .now {
                    return .init(rawValue: "", localizedString: String(localized: .cookieValueExpired))
                }
                return cookie.value == Defaults.Cookie.mystery
                    ? .init(rawValue: cookie.value, localizedString: String(localized: .cookieValueMystery))
                    : .init(rawValue: cookie.value, localizedString: "")
            },
            cookiesForURL: { url in
                store.cookies(for: url)
            },
            removeCookie: { url, key in
                store.removeValue(for: url, key: key)
            },
            checkExistence: { url, key in
                store.containsValue(for: url, key: key)
            },
            initializeCookie: { cookie, value in
                var properties = cookie.properties
                properties?[.value] = value
                return HTTPCookie(properties: properties ?? [:]) ?? HTTPCookie()
            },
            storeCookie: { cookie in
                store.store(cookie)
            },
            setCookieValue: { url, key, value, path, expiresTime, sessionOnly in
                store.setValue(
                    value,
                    for: url,
                    key: key,
                    path: path,
                    expiresTime: expiresTime,
                    sessionOnly: sessionOnly
                )
            },
            runLaunchMaintenance: { work in work() }
        )
    }
}

extension CookieClient {
    /// A client that forwards every call to whichever client `current` returns at that moment.
    ///
    /// A process holds one cookie client (`DidLoginKey`), and a hosted visual test needs the jar of the scenario it
    /// captures to be the one every reader reads, including a view that is created again after the scenario's
    /// task-local scope has ended (a page that renders from the main run loop after a step changed it). The test
    /// prepares this client once for its dependency context and points `current` at the running scenario's jar, so the
    /// jar can change from scenario to scenario while the client the process keeps does not.
    ///
    /// It lives here because most of a client's closures are private. A change stream is the one `current` returned
    /// when it was asked for: a subscription does not follow a later change of `current`.
    public static func forwarding(to current: @escaping @Sendable () -> CookieClient) -> Self {
        .init(
            clearAll: { current().clearAll() },
            cookiesDidChange: { current().cookiesDidChange() },
            getCookie: { url, key in current().getCookie(url, key) },
            cookiesForURL: { url in current().cookiesForURL(url) },
            removeCookie: { url, key in current().removeCookie(url, key) },
            checkExistence: { url, key in current().checkExistence(url, key) },
            initializeCookie: { cookie, value in current().initializeCookie(cookie, value) },
            storeCookie: { cookie in current().storeCookie(cookie) },
            setCookieValue: { url, key, value, path, expiresTime, sessionOnly in
                current().setCookieValue(url, key, value, path, expiresTime, sessionOnly)
            },
            runLaunchMaintenance: { work in await current().runLaunchMaintenance(work) }
        )
    }
}
#endif
