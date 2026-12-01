import UIKit
import Capacitor

// The app's main screen: Capacitor's web view showing snowway.app, plus the app's own native plugin.
class SnowWayViewController: CAPBridgeViewController {
    private static var pendingPath: String?

    private var loadingObserver: NSKeyValueObservation?

    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(SnowWayPlugin())
        // Swipe from the left edge to go back, like every iPhone app.
        webView?.allowsBackForwardNavigationGestures = true
        // Pull down to refresh the forecast.
        let refresh = UIRefreshControl()
        refresh.tintColor = UIColor(red: 0.4, green: 0.91, blue: 0.98, alpha: 1) // cyan-300
        refresh.addTarget(self, action: #selector(pullToRefresh), for: .valueChanged)
        webView?.scrollView.refreshControl = refresh
        loadingObserver = webView?.observe(\.isLoading, options: [.new]) { view, _ in
            if !view.isLoading { DispatchQueue.main.async { view.scrollView.refreshControl?.endRefreshing() } }
        }
        NotificationCenter.default.addObserver(forName: .snowWayOpenPath, object: nil, queue: .main) { [weak self] note in
            if let path = note.object as? String { PendingOpen.path = nil; Self.pendingPath = nil; self?.load(path: path) }
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if let path = Self.pendingPath ?? PendingOpen.path { Self.pendingPath = nil; PendingOpen.path = nil; load(path: path) }
    }

    // Opens a snowway.app page (from Siri, Spotlight or a widget tap). Waits for the web view on a cold start.
    static func open(path: String) {
        guard path.hasPrefix("/") else { return }
        if let vc = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController as? SnowWayViewController }).first,
           vc.isViewLoaded, vc.view.window != nil {
            vc.load(path: path)
        } else if let vc = (UIApplication.shared.delegate as? AppDelegate)?.window?.rootViewController as? SnowWayViewController, vc.view.window != nil {
            vc.load(path: path)
        } else {
            pendingPath = path
        }
    }

    @objc private func pullToRefresh() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if webView?.url?.host?.hasSuffix("snowway.app") == true { webView?.reload() } else { load(path: "/") }
        // Never leave the spinner stuck if the page can't load.
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in self?.webView?.scrollView.refreshControl?.endRefreshing() }
    }

    private func load(path: String) {
        // Paths can carry a query (?from=12, a crew hand-off key) or a #section: keep both and add the app's utm tags.
        guard var parts = URLComponents(string: "https://snowway.app" + path) else {
            webView?.load(URLRequest(url: SnowWayAPI.pageURL(path))); return
        }
        parts.queryItems = (parts.queryItems ?? []) + [URLQueryItem(name: "utm_source", value: "ios_app"), URLQueryItem(name: "utm_medium", value: "app")]
        if let url = parts.url { webView?.load(URLRequest(url: url)) }
    }
}

extension Notification.Name {
    static let snowWayOpenPath = Notification.Name("snowWayOpenPath")
}
