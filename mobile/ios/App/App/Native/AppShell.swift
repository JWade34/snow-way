import SwiftUI
import UIKit
import WebKit

// The app's root: a native tab bar. Powder and Near me are native screens. Crew is a native list of your crews.
// Plan and Alerts, and any crew or page opened from a native screen, show snowway.app in the one shared Capacitor
// web view (push, haptics and the plugin all live on that bridge), which moves into whichever page is showing.
// Every tab is a navigation stack, so a resort link tapped on a web page opens the native forecast in that tab.
final class AppShell: UITabBarController, UITabBarControllerDelegate {
    private(set) static weak var current: AppShell?
    static var pendingPath: String?

    let web = SnowWayViewController()
    private var powderNav: UINavigationController!
    private var nearNav: UINavigationController!
    private var crewNav: UINavigationController!
    private var planNav: UINavigationController!
    private var alertsNav: UINavigationController!
    private var plan: WebTabHost!
    private var alerts: WebTabHost!
    private var urlObserver: NSKeyValueObservation?
    private var quietUntil = Date.distantPast // page changes we started ourselves aren't "a notification opened a page"

    override func viewDidLoad() {
        super.viewDidLoad()
        Self.current = self
        delegate = self
        view.backgroundColor = UIColor(Brand.ink)

        plan = WebTabHost(shell: self, root: "/guides")
        alerts = WebTabHost(shell: self, root: "/notifications")
        powderNav = hostedNav(PowderView(), title: "Powder", symbol: "snowflake", ownStack: true)
        nearNav = hostedNav(NearMeView(), title: "Near me", symbol: "location.fill", ownStack: true)
        crewNav = hostedNav(CrewsView(), title: "Crew", symbol: "person.2.fill", ownStack: false)
        planNav = webNav(plan, title: "Plan", symbol: "map.fill")
        alertsNav = webNav(alerts, title: "Alerts", symbol: "bell.fill")
        viewControllers = [powderNav, nearNav, crewNav, planNav, alertsNav]
        tabBar.tintColor = UIColor(Brand.snow)

        // Start the web view now (off screen), so push registration and notification taps work from the first second.
        plan.loadViewIfNeeded()
        attachWeb(to: plan)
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
        // Previews and screenshots: launch straight onto a screen with SNOWWAY_OPEN=/resorts/alta (or /crew, /welcome).
        if let path = ProcessInfo.processInfo.environment["SNOWWAY_OPEN"] {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                if path == "/welcome" { UserDefaults.standard.set(false, forKey: WelcomeView.seenKey) } else { self?.route(path) }
            }
        }
        #endif
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        showWelcomeIfNeeded()
    }

    private func showWelcomeIfNeeded() {
        #if DEBUG
        if ProcessInfo.processInfo.environment["SNOWWAY_SKIP_WELCOME"] != nil { return }
        #endif
        guard !UserDefaults.standard.bool(forKey: WelcomeView.seenKey), presentedViewController == nil else { return }
        let vc = UIHostingController(rootView: WelcomeView { [weak self] in self?.dismiss(animated: true) })
        vc.modalPresentationStyle = .fullScreen
        vc.modalTransitionStyle = .crossDissolve
        present(vc, animated: false)
    }

    private func hostedNav<V: View>(_ root: V, title: String, symbol: String, ownStack: Bool) -> UINavigationController {
        let vc = BarHost(rootView: root.preferredColorScheme(.dark))
        vc.hidesBar = ownStack
        let nav = UINavigationController(rootViewController: vc)
        nav.tabBarItem = UITabBarItem(title: title, image: UIImage(systemName: symbol), tag: 0)
        // Powder and Near me use SwiftUI's own NavigationStack; the Crew list uses this one.
        if !ownStack {
            vc.title = title
            nav.navigationBar.prefersLargeTitles = true
        }
        return nav
    }

    private func webNav(_ host: WebTabHost, title: String, symbol: String) -> UINavigationController {
        let nav = UINavigationController(rootViewController: host)
        nav.tabBarItem = UITabBarItem(title: title, image: UIImage(systemName: symbol), tag: 0)
        return nav
    }

    private var selectedNav: UINavigationController? { selectedViewController as? UINavigationController }

    // MARK: Routing (Siri, widgets, Spotlight, quick actions, universal links, notifications, web links)

    static func route(_ path: String) {
        guard path.hasPrefix("/") else { return }
        if let shell = current { shell.route(path) } else { pendingPath = path }
    }

    // A web page for a native screen's button (a crew, a resort's full page, "start a crew"): pushed in the current tab.
    static func openWeb(_ path: String) {
        guard let shell = current, let nav = shell.selectedNav else { return }
        let host = WebTabHost(shell: shell, root: path)
        nav.pushViewController(host, animated: true)
    }

    // Saves what the website would have saved, so its own alert buttons show "on" for alerts set natively.
    static func rememberAlert(token: String, resortId: Int?, crewToken: String?) {
        let key = crewToken.map { "snowway_push:crew:\($0)" } ?? "snowway_push:\(resortId.map(String.init) ?? "all")"
        let js = "try{localStorage.setItem('snowway_apns_token','\(token)');localStorage.setItem('\(key)','1')}catch(e){}"
        current?.web.webView?.evaluateJavaScript(js)
    }

    func route(_ path: String) {
        let clean = path.components(separatedBy: ["?", "#"]).first ?? path
        let parts = clean.split(separator: "/").map(String.init)
        if clean == "/" || clean == "/resorts" {
            selectedIndex = 0
            NativeRouter.shared.powderPath = []
        } else if parts.count == 2, parts[0] == "resorts", !path.contains("#") {
            // Inside a web tab, the forecast opens right there; otherwise on the Powder tab.
            if let nav = selectedNav, nav === crewNav || nav === planNav || nav === alertsNav {
                nav.pushViewController(BarHost(rootView: ResortDetailView(slug: parts[1]).preferredColorScheme(.dark)), animated: true)
            } else {
                selectedIndex = 0
                NativeRouter.shared.powderPath = [parts[1]]
            }
        } else if clean == "/ski-resorts-near-me" {
            selectedIndex = 1
        } else if clean == "/crew" {
            selectedIndex = 2
            crewNav.popToRootViewController(animated: false)
        } else if clean.hasPrefix("/crew/") {
            selectedIndex = 2
            crewNav.popToRootViewController(animated: false)
            crewNav.pushViewController(WebTabHost(shell: self, root: path), animated: false)
        } else if clean.hasPrefix("/notifications") {
            selectedIndex = 4
            alertsNav.popToRootViewController(animated: false)
            show(path: path, in: alerts)
        } else {
            selectedIndex = 3
            planNav.popToRootViewController(animated: false)
            show(path: path, in: plan)
        }
    }

    private func show(path: String, in host: WebTabHost) {
        host.lastPath = path
        host.needsLoad = true
        if host.view.window != nil { attachWeb(to: host) }
    }

    // MARK: The shared web view

    func attachWeb(to host: WebTabHost) {
        if web.parent !== host {
            if let old = web.parent as? WebTabHost { old.lastURL = web.webView?.url }
            if web.parent != nil {
                web.willMove(toParent: nil)
                web.view.removeFromSuperview()
                web.removeFromParent()
            }
            host.addChild(web)
            web.view.frame = host.view.bounds
            web.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            host.view.addSubview(web.view)
            web.didMove(toParent: host)
            if !host.needsLoad, let url = host.lastURL, url != web.webView?.url { load { self.web.load(url: url) }; return }
            if host.lastURL == nil { host.needsLoad = true }
        }
        if host.needsLoad {
            host.needsLoad = false
            let path = host.lastPath ?? host.root
            load { self.web.load(path: path) }
        }
    }

    private func load(_ go: () -> Void) {
        quietUntil = Date().addingTimeInterval(4)
        go()
    }

    // A page changed while a native screen was showing (a notification tap handled by the website): show it.
    private func webNavigated(to url: URL?) {
        guard let url, Date() > quietUntil, web.view.window == nil else { return }
        guard let base = SnowWayAPI.base.host, url.host == base else { return }
        let path = url.path.isEmpty ? "/" : url.path
        if path == "/" { return } // the web view's own first load
        var full = path
        if let q = url.query { full += "?" + q }
        if path.hasPrefix("/resorts/") && path.split(separator: "/").count == 2 { route(path); return }
        // The page already loaded: show it in the matching tab without loading it again.
        let target = path.hasPrefix("/notifications") ? alerts! : plan!
        selectedIndex = target === alerts ? 4 : 3
        (target === alerts ? alertsNav : planNav)?.popToRootViewController(animated: false)
        target.lastURL = url
        target.lastPath = full
        target.needsLoad = false
        attachWeb(to: target)
    }

    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}

// A page that shows the shared web view, remembering where you were on it.
final class WebTabHost: UIViewController {
    let root: String
    var lastPath: String?
    var lastURL: URL?
    var needsLoad = true
    private unowned let shell: AppShell

    init(shell: AppShell, root: String) {
        self.shell = shell
        self.root = root
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    private var isTabRoot: Bool { navigationController?.viewControllers.first === self }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(Brand.ink)
        navigationItem.largeTitleDisplayMode = .never
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // The website has its own header, so a tab's first page hides the native bar; pushed pages keep a back button.
        navigationController?.setNavigationBarHidden(isTabRoot, animated: animated)
        shell.attachWeb(to: self)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        lastURL = shell.web.webView?.url
    }
}

// A SwiftUI screen in a tab's navigation stack. Screens with their own NavigationStack hide the UIKit bar.
final class BarHost<Content: View>: UIHostingController<Content> {
    var hidesBar = false
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(hidesBar, animated: animated)
    }
}
