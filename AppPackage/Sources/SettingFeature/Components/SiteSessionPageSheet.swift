import AppComponents
import AppTools
import ComposableArchitecture
import CookieClient
import Foundation
import SwiftUI

/// One of the site's own pages, opened from a page that cannot read it itself (E-Hentai Settings, My Tags).
///
/// These pages belong to one account, so the page opens in `SessionWebView`, seeded with the app's cookies for the
/// page's host only: it is signed in exactly when the app is. `WebView` is on WebKit's own persistent store, which
/// never holds the app's session and which logout never clears, so it must not be used for such a page. The sheet
/// shows the page alone, dismissed by swiping it down, with no bar or title.
struct SiteSessionPageSheet: View {
    @Dependency(\.cookieClient) private var cookieClient

    let url: URL

    var body: some View {
        SessionWebView(url: url, cookies: cookieClient.sessionCookies(for: url), loadsPage: Self.loadsPage)
            .ignoresSafeArea(edges: .bottom)
            .platformScrollEdgeEffect(.soft, for: .top)
            .privacyMask()
    }

    /// A stubbed UI-test launch never loads the live site: the sheet opens, seeded, on a blank page.
    private static var loadsPage: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["EHPANDA_UITEST_STUB_NETWORK"] != "1"
        #else
        true
        #endif
    }
}
