import AppComponents
import ComposableArchitecture
import CookieClient
import Foundation
import SwiftUI

/// The site's own settings page, opened from the error view when this page cannot read it.
///
/// The settings page belongs to one account, so it opens in `SessionWebView`, seeded with the app's cookies for the
/// page's host only: it is signed in exactly when the app is. My Tags' `WebView` is on WebKit's own persistent store,
/// which never holds the app's session, so it would show this page signed out. The sheet looks the same as My Tags':
/// the page alone, dismissed by swiping it down, with no bar or title.
struct EhSettingBrowserSheet: View {
    @Dependency(\.cookieClient) private var cookieClient

    let url: URL

    var body: some View {
        SessionWebView(url: url, cookies: cookieClient.sessionCookies(for: url), loadsPage: Self.loadsPage)
            .ignoresSafeArea(edges: .bottom)
            .scrollEdgeEffectStyle(.soft, for: .top)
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
