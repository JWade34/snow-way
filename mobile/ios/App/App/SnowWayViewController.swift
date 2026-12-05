import UIKit
import WebKit
import Capacitor

// The app's web screens: Capacitor's web view showing snowway.app, plus the app's own native plugin.
// Since 2.0 it lives inside AppShell's web tabs (Crew, Plan, Alerts) instead of being the whole app.
class SnowWayViewController: CAPBridgeViewController {
    private var loadingObserver: NSKeyValueObservation?
    private var navigationGuard: CancelledLoadGuard?

    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(SnowWayPlugin())
        // A page load cut short by a newer one (a notification tap or crew link at launch) isn't a connection problem.
        // Capacitor would show the offline page for it, which then reconnects to the home page and loses the link.
        // The website's own PostHog events in the app carry this install's id, so app and web events can be joined.
        let tag = "(function t(n){if(window.posthog&&posthog.register){\(Analytics.webTag)}else if(n<20){setTimeout(function(){t(n+1)},500)}})(0)"
        webView?.configuration.userContentController.addUserScript(WKUserScript(source: tag, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        if let webView, let inner = webView.navigationDelegate {
            navigationGuard = CancelledLoadGuard(inner: inner)
            webView.navigationDelegate = navigationGuard
        }
        // 2.0: every page is its own screen, so the screen's own swipe goes back. The web view's history swipe would
        // go back through the one shared web view's pages (often to the hidden home page) instead.
        webView?.allowsBackForwardNavigationGestures = false
        // Pull down to refresh the page.
        let refresh = UIRefreshControl()
        refresh.tintColor = UIColor(red: 0.4, green: 0.91, blue: 0.98, alpha: 1) // cyan-300
        refresh.addTarget(self, action: #selector(pullToRefresh), for: .valueChanged)
        webView?.scrollView.refreshControl = refresh
        loadingObserver = webView?.observe(\.isLoading, options: [.new]) { view, _ in
            if !view.isLoading { DispatchQueue.main.async { view.scrollView.refreshControl?.endRefreshing() } }
        }
    }

    // Opens a snowway.app page (from Siri, Spotlight, a widget or a link): native screens where there is one.
    static func open(path: String) {
        AppShell.route(path)
    }

    @objc private func pullToRefresh() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if webView?.url?.host == SnowWayAPI.base.host { webView?.reload() } else { load(path: "/") }
        // Never leave the spinner stuck if the page can't load.
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in self?.webView?.scrollView.refreshControl?.endRefreshing() }
    }

    func load(url: URL) {
        webView?.load(URLRequest(url: url))
    }

    func load(path: String) {
        // Paths can carry a query (?from=12, a crew hand-off key) or a #section: keep both and add the app's utm tags.
        guard var parts = URLComponents(string: SnowWayAPI.base.absoluteString + path) else {
            webView?.load(URLRequest(url: SnowWayAPI.pageURL(path))); return
        }
        parts.queryItems = (parts.queryItems ?? []) + [URLQueryItem(name: "utm_source", value: "ios_app"), URLQueryItem(name: "utm_medium", value: "app")]
        if let url = parts.url { webView?.load(URLRequest(url: url)) }
    }
}

extension Notification.Name {
    static let snowWayOpenPath = Notification.Name("snowWayOpenPath")
}

// Passes every navigation callback to Capacitor's own handler, except failures that only mean "a newer load
// replaced this one" (cancelled, or WebKit's frame load interrupted). Real errors still show the offline page.
final class CancelledLoadGuard: NSObject, WKNavigationDelegate {
    private let inner: WKNavigationDelegate

    init(inner: WKNavigationDelegate) { self.inner = inner }

    static func isReplaced(_ error: Error) -> Bool {
        let e = error as NSError
        return (e.domain == NSURLErrorDomain && e.code == NSURLErrorCancelled) || (e.domain == "WebKitErrorDomain" && e.code == 102)
    }

    override func responds(to aSelector: Selector!) -> Bool {
        super.responds(to: aSelector) || inner.responds(to: aSelector)
    }

    override func forwardingTarget(for aSelector: Selector!) -> Any? { inner }

    // A tapped link to another snowway.app page opens as its own screen, so back and swipe go one page at a time.
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
        if navigationAction.navigationType == .linkActivated, navigationAction.targetFrame?.isMainFrame != false,
           let url = navigationAction.request.url, MainActor.assumeIsolated({ AppShell.openTappedLink(url, from: webView.url) }) {
            decisionHandler(.cancel)
            return
        }
        if let capacitor = inner as? WebViewDelegationHandler {
            capacitor.webView(webView, decidePolicyFor: navigationAction) { policy in decisionHandler(policy) }
        } else {
            decisionHandler(.allow)
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        guard !Self.isReplaced(error) else { return }
        inner.webView?(webView, didFail: navigation, withError: error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        guard !Self.isReplaced(error) else { return }
        inner.webView?(webView, didFailProvisionalNavigation: navigation, withError: error)
    }
}
