import UIKit
import Capacitor

// The app's web screens: Capacitor's web view showing snowway.app, plus the app's own native plugin.
// Since 2.0 it lives inside AppShell's web tabs (Crew, Plan, Alerts) instead of being the whole app.
class SnowWayViewController: CAPBridgeViewController {
    private var loadingObserver: NSKeyValueObservation?

    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(SnowWayPlugin())
        // Swipe from the left edge to go back, like every iPhone app.
        webView?.allowsBackForwardNavigationGestures = true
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
