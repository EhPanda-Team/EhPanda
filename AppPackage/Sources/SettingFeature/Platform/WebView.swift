#if canImport(UIKit)
import AppModels
import AppTools
import OSLogExt
import SwiftUI
import UIKit
import WebKit

private let logger = Logger(category: .init(describing: WebView.self))

struct WebView: UIViewControllerRepresentable {
    private let url: URL
    private let loginDoneAction: (() -> Void)?

    init(url: URL, loginDoneAction: (() -> Void)? = nil) {
        self.url = url
        self.loginDoneAction = loginDoneAction
    }

    final class Coodinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        private var parent: WebView

        init(parent: WebView) {
            self.parent = parent
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            guard parent.url.absoluteString == Defaults.URL.webLogin.absoluteString, let webViewURL = webView.url,
                  let queryItems = URLComponents(url: webViewURL, resolvingAgainstBaseURL: false)?.queryItems,
                  queryItems.contains(where: { queryItem in
                    queryItem.name == Defaults.URL.Component.Key.code.rawValue
                        && queryItem.value == Defaults.URL.Component.Value.zeroOne.rawValue
                  })
            else { return }

            webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { cookies in
                cookies.forEach({ HTTPCookieStorage.shared.setCookie($0) })
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
                self?.parent.loginDoneAction?()
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
            logger.error("\(error, privacy: .public)")
        }
    }

    func makeCoordinator() -> WebView.Coodinator {
        Coodinator(parent: self)
    }

    func makeUIViewController(context: Self.Context) -> EmbeddedWebviewController {
        let webViewController = EmbeddedWebviewController(coordinator: context.coordinator)
        webViewController.loadUrl(url)

        return webViewController
    }

    func updateUIViewController(
        _ uiViewController: EmbeddedWebviewController,
        context: UIViewControllerRepresentableContext<WebView>
    ) {}
}

final class EmbeddedWebviewController: UIViewController {
    private var webview: WKWebView

    private weak var delegate: WebView.Coordinator?

    init(coordinator: WebView.Coordinator) {
        delegate = coordinator
        webview = WKWebView()
        webview.scrollView.topEdgeEffect.style = .soft
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        webview = WKWebView()
        webview.scrollView.topEdgeEffect.style = .soft
        super.init(coder: coder)
    }

    func loadUrl(_ url: URL) {
        let request = URLRequest(url: url)
        webview.load(request)
    }

    override func loadView() {
        webview.navigationDelegate = delegate
        webview.uiDelegate = delegate
        view = webview
    }
}
#else
import Foundation
import SwiftUI

/// macOS sign-in is built in Phase 26: until then the view is empty and never reports a completed login, so no
/// cookie is stored from it (D-13, D-22).
struct WebView: View {
    init(url: URL, loginDoneAction: (() -> Void)? = nil) {}

    var body: some View {
        EmptyView()
    }
}
#endif
