import SwiftUI
import UIKit
import WebKit

// The app's root: a native tab bar. Powder and Near me are native screens. Crew, Plan and Alerts show
// snowway.app in the one shared Capacitor web view (push, haptics and the plugin all live on that bridge),
// which moves into whichever web tab is showing.
final class AppShell: UITabBarController, UITabBarControllerDelegate {
    private(set) static weak var current: AppShell?
    static var pendingPath: String?

    let web = SnowWayViewController()
    private var crew: WebTabHost!
    private var plan: WebTabHost!
    private var alerts: WebTabHost!
    private var urlObserver: NSKeyValueObservation?
    private var quietUntil = Date.distantPast // page changes we started ourselves aren't "a notification opened a page"

    override func viewDidLoad() {
        super.viewDidLoad()
        Self.current = self
        delegate = self
        view.backgroundColor = UIColor(Brand.ink)

        crew = WebTabHost(shell: self, root: "/crew", title: "Crew", symbol: "person.2.fill")
        plan = WebTabHost(shell: self, root: "/guides", title: "Plan", symbol: "map.fill")
        alerts = WebTabHost(shell: self, root: "/notifications", title: "Alerts", symbol: "bell.fill")
        viewControllers = [
            hosted(PowderView(), title: "Powder", symbol: "snowflake"),
            hosted(NearMeView(), title: "Near me", symbol: "location.fill"),
            crew, plan, alerts
        ]
        tabBar.tintColor = UIColor(Brand.snow)

        // Start the web view now (hidden), so push registration and notification taps work from the first second.
        crew.loadViewIfNeeded()
        attachWeb(to: crew)
        urlObserver = web.webView?.observe(\.url, options: [.new]) { [weak self] view, _ in
            DispatchQueue.main.async { self?.webNavigated(to: view.url) }
        }
        NotificationCenter.default.addObserver(forName: .snowWayOpenPath, object: nil, queue: .main) { note in
            if let path = note.object as? String { PendingOpen.path = nil; AppShell.route(path) }
        }
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            if let path = PendingOpen.path { PendingOpen.path = nil; AppShell.route(path) }
        }
        if let path = Self.pendingPath ?? PendingOpen.path { Self.pendingPath = nil; PendingOpen.path = nil; route(path) }
        #if DEBUG
        // Previews and screenshots: launch straight onto a screen with SNOWWAY_OPEN=/resorts/alta (or /crew, /ski-resorts-near-me).
        if let path = ProcessInfo.processInfo.environment["SNOWWAY_OPEN"] {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.route(path) }
        }
        #endif
    }

    private func hosted<V: View>(_ root: V, title: String, symbol: String) -> UIViewController {
        let vc = UIHostingController(rootView: root.preferredColorScheme(.dark))
        vc.tabBarItem = UITabBarItem(title: title, image: UIImage(systemName: symbol), tag: 0)
        return vc
    }

    // MARK: Routing (Siri, widgets, Spotlight, quick actions, universal links, notifications)

    static func route(_ path: String) {
        guard path.hasPrefix("/") else { return }
        if let shell = current { shell.route(path) } else { pendingPath = path }
    }

    static func openWeb(_ path: String) {
        current?.show(path: path, in: current?.host(for: path))
    }

    func route(_ path: String) {
        let clean = path.components(separatedBy: ["?", "#"]).first ?? path
        let parts = clean.split(separator: "/").map(String.init)
        if clean == "/" || clean == "/resorts" {
            selectedIndex = 0
            NativeRouter.shared.powderPath = []
        } else if parts.count == 2, parts[0] == "resorts", !path.contains("#") {
            selectedIndex = 0
            NativeRouter.shared.powderPath = [parts[1]]
        } else if clean == "/ski-resorts-near-me" {
            selectedIndex = 1
        } else {
            show(path: path, in: host(for: path))
        }
    }

    private func host(for path: String) -> WebTabHost {
        if path.hasPrefix("/crew") { return crew }
        if path.hasPrefix("/notifications") { return alerts }
        return plan
    }

    private func show(path: String, in host: WebTabHost?) {
        guard let host else { return }
        host.lastPath = path
        host.needsLoad = true
        if selectedViewController === host { attachWeb(to: host) } else { selectedViewController = host }
    }

    // MARK: The shared web view

    func attachWeb(to host: WebTabHost) {
        if web.parent !== host {
            if web.parent != nil {
                (web.parent as? WebTabHost)?.lastURL = web.webView?.url
                web.willMove(toParent: nil)
                web.view.removeFromSuperview()
                web.removeFromParent()
            }
            host.addChild(web)
            web.view.frame = host.view.bounds
            web.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            host.view.addSubview(web.view)
            web.didMove(toParent: host)
            if !host.needsLoad, let url = host.lastURL, url != web.webView?.url { quietUntil = Date().addingTimeInterval(4); web.load(url: url); return }
            if host.lastURL == nil { host.needsLoad = true }
        }
        if host.needsLoad {
            host.needsLoad = false
            quietUntil = Date().addingTimeInterval(4)
            web.load(path: host.lastPath ?? host.root)
        }
    }

    // A page changed while a native tab was showing (a notification tap handled by the website): show it.
    private func webNavigated(to url: URL?) {
        guard let url, !(selectedViewController is WebTabHost), Date() > quietUntil else { return }
        guard let base = SnowWayAPI.base.host, url.host == base else { return }
        let path = url.path.isEmpty ? "/" : url.path
        if path == "/" { return } // the web view's own first load
        let target = host(for: path)
        target.lastURL = url
        target.needsLoad = false
        selectedViewController = target
    }

    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}

// A tab that shows the shared web view, remembering where you were in that tab.
final class WebTabHost: UIViewController {
    let root: String
    var lastPath: String?
    var lastURL: URL?
    var needsLoad = true
    private unowned let shell: AppShell

    init(shell: AppShell, root: String, title: String, symbol: String) {
        self.shell = shell
        self.root = root
        super.init(nibName: nil, bundle: nil)
        tabBarItem = UITabBarItem(title: title, image: UIImage(systemName: symbol), tag: 0)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(Brand.ink)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        shell.attachWeb(to: self)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        lastURL = shell.web.webView?.url
    }
}
