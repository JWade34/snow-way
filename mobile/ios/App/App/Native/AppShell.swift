import SwiftUI
import UIKit
import WebKit

// The app's root: a native tab bar. Every tab's first screen is native (Powder, Near me, Crew, Plan, Alerts). Any
// crew, trip, guide or other page opened from them shows snowway.app in the one shared Capacitor web view (push,
// haptics and the plugin all live on that bridge), which moves into whichever page is showing. Until a page needs
// it, the web view waits in a hidden host, already loaded, so push registration and notification taps work from
// the first second. Every tab is a navigation stack, so a resort link tapped on a web page opens the native forecast.
final class AppShell: UITabBarController, UITabBarControllerDelegate {
    private(set) static weak var current: AppShell?
    static var pendingNewCrew = false // a "start a crew" link the Crew tab hasn't opened yet
    static var pendingPath: String?

    let web = SnowWayViewController()
    private var powderNav: UINavigationController!
    private var nearNav: UINavigationController!
    private var crewNav: UINavigationController!
    private var planNav: UINavigationController!
    private var skiNav: UINavigationController!
    // Tab positions (2.1: Ski in the middle; Alerts moved into your profile as a sheet).
    enum Tab { static let powder = 0, near = 1, ski = 2, crew = 3, plan = 4 }
    private var bridge: WebTabHost! // never on screen: holds the web view until a page shows it
    private var urlObserver: NSKeyValueObservation?
    private var quietUntil = Date.distantPast // page changes we started ourselves aren't "a notification opened a page"

    override func viewDidLoad() {
        super.viewDidLoad()
        Self.current = self
        Reconnect.start()
        SkiDayStore.publishSeason() // the Season widget, for days saved before it existed (and a new season in August)
        delegate = self
        view.backgroundColor = UIColor(Brand.ink)

        bridge = WebTabHost(shell: self, root: "/")
        powderNav = hostedNav(PowderView(), title: "Powder", symbol: "snowflake", ownStack: true)
        nearNav = hostedNav(NearMeView(), title: "Near me", symbol: "location.fill", ownStack: true)
        crewNav = hostedNav(CrewsView(), title: "Crew", symbol: "person.2.fill", ownStack: false)
        planNav = hostedNav(PlanView(), title: "Plan", symbol: "map.fill", ownStack: true)
        skiNav = hostedNav(TrackView(), title: "Track", symbol: "figure.skiing.downhill", ownStack: true)
        viewControllers = [powderNav, nearNav, skiNav, crewNav, planNav]
        tabBar.tintColor = .white

        // Start the web view now (off screen), so push registration and notification taps work from the first second.
        bridge.loadViewIfNeeded()
        attachWeb(to: bridge)
        urlObserver = web.webView?.observe(\.url, options: [.new]) { [weak self] view, _ in
            DispatchQueue.main.async { self?.webNavigated(to: view.url) }
        }
        NotificationCenter.default.addObserver(forName: .snowWayOpenPath, object: nil, queue: .main) { note in
            if let path = note.object as? String { PendingOpen.path = nil; AppShell.route(path) }
        }
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            if let path = PendingOpen.path { PendingOpen.path = nil; AppShell.route(path) }
            self?.refreshAlertsBadge()
        }
        refreshAlertsBadge()
        if let path = Self.pendingPath ?? PendingOpen.path { Self.pendingPath = nil; PendingOpen.path = nil; route(path) }
        #if DEBUG
        // Previews and screenshots: launch straight onto a screen with SNOWWAY_OPEN=/resorts/alta (or /crew, /welcome).
        // SNOWWAY_RETAP=5 taps the current tab again after 5 seconds (checks "back to the tab's main screen").
        if let wait = ProcessInfo.processInfo.environment["SNOWWAY_RETAP"].flatMap(Double.init) {
            DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in
                guard let self, let current = self.selectedViewController else { return }
                _ = self.tabBarController(self, shouldSelect: current)
            }
        }
        if ProcessInfo.processInfo.environment["SNOWWAY_TRIPCARD"] != nil { TripShareCard.writeSample() }
        // SNOWWAY_PLAN_HERE=Mt. Baker does what "Plan a trip here" on that resort does, after the SNOWWAY_OPEN screen loads.
        if let name = ProcessInfo.processInfo.environment["SNOWWAY_PLAN_HERE"] {
            DispatchQueue.main.asyncAfter(deadline: .now() + 6) { Self.planTrip(at: name) }
        }
        // SNOWWAY_PUSH_TAP=/resorts/mt-baker?utm_campaign=powder_alert routes the way a tapped notification does, after 6 s.
        if let url = ProcessInfo.processInfo.environment["SNOWWAY_PUSH_TAP"], let path = PushRouter.path(url) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 6) { Self.route(path) }
        }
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
        // Powder and Near me use SwiftUI's own NavigationStack; the Crew list uses this one, with its own big title
        // row in the page (TabTitle), so the bar stays small and the title fades in as the page scrolls.
        return nav
    }

    private func webNav(_ host: WebTabHost, title: String, symbol: String) -> UINavigationController {
        let nav = UINavigationController(rootViewController: host)
        nav.tabBarItem = UITabBarItem(title: title, image: UIImage(systemName: symbol), tag: 0)
        return nav
    }

    private var selectedNav: UINavigationController? { selectedViewController as? UINavigationController }

    // Back one screen on the current tab (SwiftUI's dismiss doesn't pop a screen UIKit pushed).
    static func pop() { current?.selectedNav?.popViewController(animated: true) }

    // MARK: Routing (Siri, widgets, Spotlight, quick actions, universal links, notifications, web links)

    static func route(_ path: String) {
        guard path.hasPrefix("/") else { return }
        if let shell = current { shell.route(path) } else { pendingPath = path }
    }

    // A link tapped inside a pushed web page: a new screen for it (a resort opens natively). Returns false to let the
    // web view handle it (other sites, the same page with a #section, the hidden launch page).
    static func openTappedLink(_ url: URL, from page: URL?) -> Bool {
        guard let shell = current, let host = shell.web.parent as? WebTabHost, let nav = host.navigationController,
              nav.viewControllers.first !== host, url.host == SnowWayAPI.base.host else { return false }
        guard ready(nav) else { return true } // a second tap while the first page slides in
        if let page, page.path == url.path, page.query == url.query { return false } // a #section on this page
        var path = url.path.isEmpty ? "/" : url.path
        if let q = url.query { path += "?" + q }
        if let f = url.fragment { path += "#" + f }
        let tripParts = url.path.split(separator: "/")
        if tripParts.count == 2, tripParts[0] == "trip", tripParts[1].count == 8, url.query == nil, url.fragment == nil {
            openTrip(String(tripParts[1])) // a trip link on a web page: the native trip screen
            return true
        }
        let crewParts = url.path.split(separator: "/")
        if crewParts.count == 2, crewParts[0] == "crew", crewParts[1].count == 8, url.query == nil, url.fragment == nil, crewParts[1] != "find" {
            openCrew(String(crewParts[1])) // a crew link on a web page: the native crew screen
            return true
        }
        if url.path == "/crew/new" || url.path == "/notifications" || url.path == "/plan" && url.query == nil {
            shell.route(url.path) // these have native screens
            return true
        }
        let parts = url.path.split(separator: "/")
        if parts.count == 2, parts[0] == "resorts", url.fragment == nil {
            nav.pushViewController(BarHost(rootView: ResortDetailView(slug: String(parts[1])).preferredColorScheme(.dark)), animated: true)
            return true
        }
        host.lastURL = page
        nav.pushViewController(WebTabHost(shell: shell, root: path), animated: true)
        return true
    }

    // Remembers a crew on this phone: asks for its one-time claim link directly and hands the crew cookies it sets to
    // the web view's cookie store (where every crew screen reads them). The web view never moves, so whatever page
    // is on screen stays put.
    static func rememberCrew(claimPath: String) {
        Task { await ClaimFetcher.claim(claimPath) }
    }

    // A double tap mustn't push the same screen twice: no push while another push or pop is still animating.
    private static func ready(_ nav: UINavigationController) -> Bool { nav.transitionCoordinator == nil }

    // A native screen pushed in the current tab (a resort from a crew page, say).
    static func push<V: View>(_ view: V) {
        guard let nav = current?.selectedNav, ready(nav) else { return }
        nav.pushViewController(BarHost(rootView: view.preferredColorScheme(.dark)), animated: true)
    }

    // The Plan tab, set to plan for one crew.
    static func planWithCrew(_ token: String) {
        current?.route("/plan")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { NotificationCenter.default.post(name: .snowWayPlanCrew, object: token) }
    }

    // The Plan tab, set to one resort, asking for the dates ("Plan a trip here" on a resort). Kept in pendingPlanPlace
    // too, so a Plan tab that hasn't been built yet still picks it up when it appears.
    static var pendingPlanPlace: String?
    static func planTrip(at resortName: String) {
        pendingPlanPlace = resortName
        current?.route("/plan")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { NotificationCenter.default.post(name: .snowWayPlanPlace, object: resortName) }
    }

    // A trip's page: the native screen, pushed in the current tab.
    static func openTrip(_ token: String) { push(TripView(token: token)) }

    // A crew's page: the native screen, in the Crew tab.
    static func openCrew(_ token: String) {
        guard let shell = current, ready(shell.crewNav) else { return }
        shell.selectedIndex = Tab.crew
        shell.crewNav.pushViewController(BarHost(rootView: CrewDetailView(token: token).preferredColorScheme(.dark)), animated: true)
    }

    // A web page for a native screen's button (a crew, a resort's full page, "start a crew"): pushed in the current tab.
    static func openWeb(_ path: String) {
        guard let shell = current, let nav = shell.selectedNav, ready(nav) else { return }
        let host = WebTabHost(shell: shell, root: path)
        nav.pushViewController(host, animated: true)
    }

    // Saves what the website would have saved, so its own alert buttons show "on" for alerts set natively.
    static func rememberAlert(token: String, resortId: Int?, crewToken: String?) {
        let key = crewToken.map { "snowway_push:crew:\($0)" } ?? "snowway_push:\(resortId.map(String.init) ?? "all")"
        let js = "try{localStorage.setItem('snowway_apns_token','\(token)');localStorage.setItem('\(key)','1')}catch(e){}"
        current?.web.webView?.evaluateJavaScript(js)
    }

    // Tracking tags (?utm_...) don't change which screen a link means: drop them, so a crew alert's link still
    // opens the native crew screen.
    static func withoutTracking(_ path: String) -> String {
        guard var parts = URLComponents(string: path), let items = parts.queryItems else { return path }
        let kept = items.filter { !$0.name.hasPrefix("utm_") }
        parts.queryItems = kept.isEmpty ? nil : kept
        return parts.string ?? path
    }

    func route(_ link: String) {
        let path = Self.withoutTracking(link)
        let clean = path.components(separatedBy: ["?", "#"]).first ?? path
        // A sheet is up (Alerts, the profile): close it first, or the page opens out of sight beneath it.
        if let shown = presentedViewController, !shown.isBeingDismissed, !clean.hasPrefix("/notifications"), !(parts(clean).first == "r") {
            shown.dismiss(animated: true) { [weak self] in self?.route(path) }
            return
        }
        let parts = clean.split(separator: "/").map(String.init)
        if clean == "/" || clean == "/resorts" {
            selectedIndex = 0
            NativeRouter.shared.powderPath = []
        } else if parts.count == 2, parts[0] == "resorts", !path.contains("#") {
            // Inside a web tab, the forecast opens right there; otherwise on the Powder tab.
            if let nav = selectedNav, nav === crewNav || nav === planNav || nav === skiNav {
                nav.pushViewController(BarHost(rootView: ResortDetailView(slug: parts[1]).preferredColorScheme(.dark)), animated: true)
            } else {
                selectedIndex = 0
                NativeRouter.shared.powderPath = [parts[1]]
            }
        } else if clean == "/ski-resorts-near-me" {
            selectedIndex = 1
        } else if clean == "/ski" || clean.hasPrefix("/ski/") {
            selectedIndex = Tab.ski
            skiNav.popToRootViewController(animated: false)
            if clean == "/ski/start" { // Control Center, the Action button or Siri: start recording
                TrackStart.pending = true
                NotificationCenter.default.post(name: .snowWayStartDay, object: nil)
            }
        } else if clean == "/crew/new" {
            selectedIndex = Tab.crew
            crewNav.popToRootViewController(animated: false)
            // The Crew tab may not exist yet on a cold launch: it also checks this flag when it appears.
            AppShell.pendingNewCrew = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { NotificationCenter.default.post(name: .snowWayNewCrew, object: nil) }
        } else if clean == "/crew" {
            selectedIndex = Tab.crew
            crewNav.popToRootViewController(animated: false)
        } else if parts.count == 2, parts[0] == "r", parts[1].count == 8 {
            presentRideInvite(parts[1]) // a friend tagged you on their ski day: add it and ride as a crew
        } else if parts.count == 2, parts[0] == "trip", parts[1].count == 8, !path.contains("?"), !path.contains("#") {
            Self.openTrip(parts[1]) // a trip link (notification, Siri): the native trip screen in the current tab
        } else if clean.hasPrefix("/crew/"), parts.count == 2, parts[1].count == 8, !path.contains("?"), !path.contains("#") {
            // A crew link with nothing extra: the native crew screen. Invites (?from=), claims and #sections stay web.
            crewNav.popToRootViewController(animated: false)
            Self.openCrew(parts[1])
        } else if clean.hasPrefix("/crew/") {
            selectedIndex = Tab.crew
            crewNav.popToRootViewController(animated: false)
            crewNav.pushViewController(WebTabHost(shell: self, root: path), animated: false)
        } else if clean.hasPrefix("/notifications") {
            // Alerts (recent alerts and every setting), over whatever tab is showing.
            presentAlerts()
        } else if clean == "/plan" && !path.contains("?") {
            selectedIndex = Tab.plan
            planNav.popToRootViewController(animated: false)
        } else {
            // Any other page (a trip, a guide, a deal): on the Plan tab, over the native planner.
            selectedIndex = Tab.plan
            planNav.popToRootViewController(animated: false)
            planNav.pushViewController(WebTabHost(shell: self, root: path), animated: false)
        }
    }

    private func parts(_ clean: String) -> [String] { clean.split(separator: "/").map(String.init) }

    // The red dot on Alerts: how many notifications this phone got that it hasn't seen yet.
    func refreshAlertsBadge() {
        Task { @MainActor in
            let unseen = (await NativeAlerts.inbox() ?? []).filter { !$0.seen }.count
            setAlertsBadge(unseen)
        }
    }

    // The unseen count shows as a dot on your profile picture (Alerts lives in the profile now).
    func setAlertsBadge(_ count: Int) {
        AlertsBadge.shared.unseen = count
    }

    // Alerts as a sheet over the current tab.
    // "Justin tagged you": a friend's ride tag link, over whatever tab is showing.
    func presentRideInvite(_ token: String) {
        if let shown = presentedViewController {
            // The welcome screen closing (Paste on first launch): wait for it. Anything else open: close it first.
            if shown.isBeingDismissed {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.presentRideInvite(token) }
            } else {
                shown.dismiss(animated: false) { [weak self] in self?.presentRideInvite(token) }
            }
            return
        }
        let host = UIHostingController(rootView: RideInviteView(token: token, close: { [weak self] in self?.dismiss(animated: true) }).preferredColorScheme(.dark))
        present(host, animated: true)
    }

    func presentAlerts() {
        guard presentedViewController == nil || presentedViewController?.isBeingDismissed == true else {
            presentedViewController?.dismiss(animated: false) { [weak self] in self?.presentAlerts() }
            return
        }
        let host = UIHostingController(rootView: AlertsView(onDone: { [weak self] in self?.dismiss(animated: true) }).preferredColorScheme(.dark))
        AlertsBadge.shared.open = true
        present(host, animated: true)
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
            web.view.translatesAutoresizingMaskIntoConstraints = false
            host.view.addSubview(web.view)
            // A pushed page has a native back bar (and iPad has its floating tab bar): start the page below them,
            // so the bars never cover the website's own header.
            let belowBars = host.navigationController?.viewControllers.first !== host
            NSLayoutConstraint.activate([
                web.view.topAnchor.constraint(equalTo: belowBars ? host.view.safeAreaLayoutGuide.topAnchor : host.view.topAnchor),
                web.view.leadingAnchor.constraint(equalTo: host.view.leadingAnchor),
                web.view.trailingAnchor.constraint(equalTo: host.view.trailingAnchor),
                web.view.bottomAnchor.constraint(equalTo: host.view.bottomAnchor),
            ])
            web.didMove(toParent: host)
            if !host.needsLoad, let url = host.lastURL, url != web.webView?.url { load { self.web.load(url: url) }; return }
            if host.lastURL == nil { host.needsLoad = true }
        }
        #if DEBUG
        // Screenshots: SNOWWAY_TAP_LINK=<css selector> taps that link on the first pushed page, to check back goes one step.
        if let selector = ProcessInfo.processInfo.environment["SNOWWAY_TAP_LINK"], host.navigationController?.viewControllers.count == 2 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
                self?.web.webView?.evaluateJavaScript("var a=document.querySelector('\(selector)'); a && a.click()")
            }
        }
        #endif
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
        if path.hasPrefix("/notifications") || path == "/plan" { route(full); return } // native screens
        if path.hasPrefix("/crew") { route(full); return }
        // The page already loaded: show it on the Plan tab without loading it again.
        selectedIndex = Tab.plan
        planNav.popToRootViewController(animated: false)
        let host = WebTabHost(shell: self, root: full)
        host.lastURL = url
        host.lastPath = full
        host.needsLoad = false
        planNav.pushViewController(host, animated: false)
    }

    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    // Tapping the tab you're on: back to that tab's main screen; tapping again scrolls it to the top.
    func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        guard viewController === selectedViewController, let nav = viewController as? UINavigationController,
              let tab = viewControllers?.firstIndex(of: viewController) else { return true }
        let wasDeep = nav.viewControllers.count > 1
        nav.popToRootViewController(animated: true)
        NotificationCenter.default.post(name: .snowWayTabReselected, object: tab, userInfo: ["wasDeep": wasDeep])
        return false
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
        // The top of the app skin's sky (application.css), so the strip under the back bar runs into the page.
        view.backgroundColor = UIColor(red: 34 / 255, green: 66 / 255, blue: 106 / 255, alpha: 1)
        navigationItem.largeTitleDisplayMode = .never
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // The website has its own header, so a tab's first page hides the native bar; pushed pages keep a back button.
        navigationController?.setNavigationBarHidden(isTabRoot, animated: animated)
        shell.attachWeb(to: self)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !isTabRoot, let web = shell.web.webView else { return }
        // Like a native screen: the page's title fades into the bar once its own big title scrolls away.
        scrollWatch = web.scrollView.observe(\.contentOffset, options: [.new]) { [weak self] view, _ in
            MainActor.assumeIsolated { self?.showTitle(view.contentOffset.y > 140) }
        }
        navigationItem.rightBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "square.and.arrow.up"), primaryAction: UIAction { [weak self] _ in
            self?.share()
        })
        navigationItem.rightBarButtonItem?.accessibilityLabel = "Share"
    }

    private var scrollWatch: NSKeyValueObservation?
    private var titleShown = false

    private func showTitle(_ on: Bool) {
        guard on != titleShown else { return }
        titleShown = on
        // "How to Ski Powder: Technique and Gear | SnowWay" -> "How to Ski Powder"
        let full = shell.web.webView?.title ?? ""
        let short = full.components(separatedBy: " | ").first?.components(separatedBy: ": ").first ?? full
        let fade = CATransition()
        fade.duration = 0.15
        navigationController?.navigationBar.layer.add(fade, forKey: "title")
        navigationItem.title = on ? short : nil
    }

    // The page's public address (no app tags), in the share sheet.
    private func share() {
        guard let url = shell.web.webView?.url, var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return }
        parts.queryItems = parts.queryItems?.filter { !$0.name.hasPrefix("utm_") }
        if parts.queryItems?.isEmpty == true { parts.queryItems = nil }
        parts.scheme = "https"; parts.host = "snowway.app"; parts.port = nil
        guard let clean = parts.url else { return }
        Analytics.capture("page_shared", ["path": clean.path])
        let sheet = UIActivityViewController(activityItems: [clean], applicationActivities: nil)
        sheet.popoverPresentationController?.barButtonItem = navigationItem.rightBarButtonItem
        present(sheet, animated: true)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        lastURL = shell.web.webView?.url
        scrollWatch = nil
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

// Fetches a crew claim link without following its redirect and copies the cookies it sets into the web view's store.
private final class ClaimFetcher: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil) // the cookies are on the redirect itself
    }

    @MainActor static func claim(_ path: String) async {
        var parts = URLComponents(url: NativeAPI.base, resolvingAgainstBaseURL: false)!
        let pieces = path.split(separator: "?", maxSplits: 1).map(String.init)
        parts.path = pieces[0]
        parts.percentEncodedQuery = pieces.count > 1 ? pieces[1] : nil
        guard let url = parts.url else { return }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.httpShouldHandleCookies = false
        request.setValue("SnowWay/2 (iPhone) SnowWayApp/1.0 (iOS) SnowWayTabs/1", forHTTPHeaderField: "User-Agent")
        await CrewPageStore.addCrewCookies(to: &request) // the crews this phone already has, so the list grows
        let session = URLSession(configuration: .ephemeral, delegate: ClaimFetcher(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        guard let (_, response) = try? await session.data(for: request), let http = response as? HTTPURLResponse else { return }
        let fields = http.allHeaderFields.reduce(into: [String: String]()) { $0["\($1.key)"] = "\($1.value)" }
        let store = WKWebsiteDataStore.default().httpCookieStore
        for cookie in HTTPCookie.cookies(withResponseHeaderFields: fields, for: url) { await store.setCookie(cookie) }
    }
}
