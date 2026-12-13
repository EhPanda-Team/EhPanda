import Foundation
import WebKit

/// Where the session is written and the page loaded: the web view's own store, or a recording stand-in in tests.
@MainActor
protocol SessionWebViewTarget {
    func setCookie(_ cookie: HTTPCookie) async
    func load(_ request: URLRequest)
}

enum SessionWebViewSeeding {
    /// Writes every cookie into the target's store, each awaited, and only then loads `url`, so the first request
    /// already carries the session. A cancelled seeding (the sheet went away) loads nothing.
    @MainActor
    static func seedThenLoad(
        cookies: [HTTPCookie], url: URL, loadsPage: Bool, into target: some SessionWebViewTarget
    ) async {
        for cookie in cookies {
            await target.setCookie(cookie)
        }
        guard loadsPage, !Task.isCancelled else { return }
        target.load(URLRequest(url: url))
    }
}

@MainActor
struct WebKitSessionTarget: SessionWebViewTarget {
    let webView: WKWebView
    let cookieStore: WKHTTPCookieStore

    func setCookie(_ cookie: HTTPCookie) async {
        await cookieStore.setCookie(cookie)
    }

    func load(_ request: URLRequest) {
        webView.load(request)
    }
}
