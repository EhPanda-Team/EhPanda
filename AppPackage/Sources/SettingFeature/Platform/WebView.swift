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
#elseif os(macOS)
import AppKit
import AppModels
import AppTools
import OSLogExt
import SwiftUI
import WebKit

private let logger = Logger(category: .init(describing: WebView.self))

/// Hosts the macOS sign-in web page on WebKit's default store and forwards authenticated cookies on completion.
struct WebView: NSViewControllerRepresentable {
    private let url: URL
    private let loginDoneAction: (() -> Void)?

    init(url: URL, loginDoneAction: (() -> Void)? = nil) {
        self.url = url
        self.loginDoneAction = loginDoneAction
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var parent: WebView
        private var completionTask: Task<Void, Never>?

        init(parent: WebView) {
            self.parent = parent
        }

        func cancelCompletion() {
            completionTask?.cancel()
            completionTask = nil
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            guard parent.url.absoluteString == Defaults.URL.webLogin.absoluteString,
                  let webViewURL = webView.url,
                  let queryItems = URLComponents(url: webViewURL, resolvingAgainstBaseURL: false)?.queryItems,
                  queryItems.contains(where: { queryItem in
                      queryItem.name == Defaults.URL.Component.Key.code.rawValue
                          && queryItem.value == Defaults.URL.Component.Value.zeroOne.rawValue
                  })
            else { return }

            completionTask?.cancel()
            let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
            completionTask = Task { [weak self] in
                let cookies = await cookieStore.allCookies()
                for cookie in cookies {
                    HTTPCookieStorage.shared.setCookie(cookie)
                }
                do {
                    try await Task.sleep(for: .seconds(3))
                } catch {
                    return
                }
                guard !Task.isCancelled else { return }
                self?.parent.loginDoneAction?()
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
            logger.error("\(error, privacy: .public)")
        }

        func webView(
            _ webView: WKWebView,
            didFailProvisionalNavigation navigation: WKNavigation!,
            withError error: any Error
        ) {
            logger.error("\(error, privacy: .public)")
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeNSViewController(context: Self.Context) -> EmbeddedWebViewController {
        let webViewController = EmbeddedWebViewController(coordinator: context.coordinator)
        webViewController.loadURL(url)
        return webViewController
    }

    func updateNSViewController(_ nsViewController: EmbeddedWebViewController, context: Self.Context) {
        context.coordinator.parent = self
    }

    static func dismantleNSViewController(
        _ nsViewController: EmbeddedWebViewController,
        coordinator: Coordinator
    ) {
        coordinator.cancelCompletion()
    }
}

final class EmbeddedWebViewController: NSViewController {
    private let webview: WKWebView
    private weak var delegate: WebView.Coordinator?

    init(coordinator: WebView.Coordinator) {
        delegate = coordinator
        webview = WKWebView()
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("EmbeddedWebViewController is built in code, never from a nib or a storyboard.")
    }

    func loadURL(_ url: URL) {
        webview.load(URLRequest(url: url))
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

struct WebView: View {
    init(url: URL, loginDoneAction: (() -> Void)? = nil) {}

    var body: some View {
        EmptyView()
    }
}
#endif
