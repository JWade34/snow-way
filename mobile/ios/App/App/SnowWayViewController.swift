import UIKit
import Capacitor

// The app's main screen: Capacitor's web view showing snowway.app, plus the app's own native plugin.
class SnowWayViewController: CAPBridgeViewController {
    private static var pendingPath: String?

    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(SnowWayPlugin())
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

    private func load(path: String) {
        // Paths can carry a query (?from=12, a crew hand-off key): keep it and add the app's utm tags.
        if let q = path.firstIndex(of: "?"), let url = URL(string: "https://snowway.app" + path[..<q] + "?" + path[path.index(after: q)...] + "&utm_source=ios_app&utm_medium=app") {
            webView?.load(URLRequest(url: url))
        } else {
            webView?.load(URLRequest(url: SnowWayAPI.pageURL(path)))
        }
    }
}

extension Notification.Name {
    static let snowWayOpenPath = Notification.Name("snowWayOpenPath")
}
