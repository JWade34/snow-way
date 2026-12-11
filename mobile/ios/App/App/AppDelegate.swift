import UIKit
import Capacitor
import CoreSpotlight
import UserNotifications

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // 2.0: a native tab bar is the root (AppShell). The storyboard is no longer the entry point.
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.overrideUserInterfaceStyle = .dark // SnowWay is a dark app; native bars and titles match the site
        window?.rootViewController = AppShell()
        window?.makeKeyAndVisible()
        // Buttons on a long-pressed notification. The ids reach pwa.js as actionId; "stay" opens the lodging page.
        let forecast = UNNotificationAction(identifier: "forecast", title: "See forecast", options: [.foreground], icon: .init(systemImageName: "cloud.snow"))
        let stay = UNNotificationAction(identifier: "stay", title: "Places to stay", options: [.foreground], icon: .init(systemImageName: "bed.double"))
        let deal = UNNotificationAction(identifier: "deal", title: "See the deal", options: [.foreground], icon: .init(systemImageName: "tag"))
        // A tapped notification opens its screen natively (2.0 has no web page on screen to send it to). Capacitor's
        // own handler is off (ios.handleApplicationNotifications false in capacitor.config.json).
        UNUserNotificationCenter.current().delegate = PushRouter.shared
        UNUserNotificationCenter.current().setNotificationCategories([
            UNNotificationCategory(identifier: "POWDER_ALERT", actions: [forecast, stay], intentIdentifiers: [], options: []),
            UNNotificationCategory(identifier: "GEAR_DEAL", actions: [deal], intentIdentifiers: [], options: [])
        ])
        let defaults = UserDefaults.standard
        defaults.set(defaults.integer(forKey: "snowway.sessions") + 1, forKey: "snowway.sessions")
        // Older builds kept the pass only in the app's own defaults: share it with the widgets once.
        let group = UserDefaults(suiteName: SnowWayAPI.phoneGroup)
        if group?.string(forKey: SnowWayAPI.passKey) == nil, let pass = defaults.string(forKey: SnowWayAPI.passKey) {
            group?.set(pass, forKey: SnowWayAPI.passKey)
        }
        if #available(iOS 16.0, *) { SnowWayShortcuts.updateAppShortcutParameters() }
        StormActivityManager.start()
        // Long-press the app icon: quick actions. A cold launch from one opens its page once the web view is up.
        application.shortcutItems = Self.quickActions
        if let item = launchOptions?[.shortcutItem] as? UIApplicationShortcutItem, let path = item.userInfo?["path"] as? String {
            SnowWayViewController.open(path: path)
            return false
        }
        return true
    }

    static let quickActions: [UIApplicationShortcutItem] = [
        ("Where's the powder", "/", "snowflake"),
        ("My mountains", "/#my-mountains", "star"),
        ("Near me", "/ski-resorts-near-me", "location"),
        ("My crew", "/crew", "person.3")
    ].map { title, path, icon in
        UIApplicationShortcutItem(type: "app.snowway.\(icon)", localizedTitle: title, localizedSubtitle: nil,
                                  icon: UIApplicationShortcutIcon(systemImageName: icon), userInfo: ["path": path as NSString])
    }

    func application(_ application: UIApplication, performActionFor shortcutItem: UIApplicationShortcutItem, completionHandler: @escaping (Bool) -> Void) {
        guard let path = shortcutItem.userInfo?["path"] as? String else { return completionHandler(false) }
        SnowWayViewController.open(path: path)
        completionHandler(true)
    }

    func applicationWillResignActive(_ application: UIApplication) {
        // Sent when the application is about to move from active to inactive state. This can occur for certain types of temporary interruptions (such as an incoming phone call or SMS message) or when the user quits the application and it begins the transition to the background state.
        // Use this method to pause ongoing tasks, disable timers, and invalidate graphics rendering callbacks. Games should use this method to pause the game.
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        // Use this method to release shared resources, save user data, invalidate timers, and store enough application state information to restore your application to its current state in case it is terminated later.
        // If your application supports background execution, this method is called instead of applicationWillTerminate: when the user quits.
    }

    func applicationWillEnterForeground(_ application: UIApplication) {
        // Called as part of the transition from the background to the active state; here you can undo many of the changes made on entering the background.
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        // Restart any tasks that were paused (or not yet started) while the application was inactive. If the application was previously in the background, optionally refresh the user interface.
    }

    func applicationWillTerminate(_ application: UIApplication) {
        // Called when the application is about to terminate. Save data if appropriate. See also applicationDidEnterBackground:.
    }

    // Hands the APNs device token to Capacitor's PushNotifications plugin, which passes it to snowway.app.
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        // Kept natively too, so the storm tracker can register without the web view.
        UserDefaults.standard.set(deviceToken.map { String(format: "%02x", $0) }.joined(), forKey: StormActivityManager.deviceTokenKey)
        StormActivityManager.start()
        NotificationCenter.default.post(name: .capacitorDidRegisterForRemoteNotifications, object: deviceToken)
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        NotificationCenter.default.post(name: .capacitorDidFailToRegisterForRemoteNotifications, object: error)
    }

    func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        // Widget taps open snowway://resorts/vail (or snowway:///) in the app.
        if url.scheme == "snowway" {
            var path = "/" + [url.host, url.path].compactMap { $0 }.joined().trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            if let query = url.query, !query.isEmpty { path += "?" + query } // e.g. a crew hand-off key
            SnowWayViewController.open(path: path)
            return true
        }
        // Called when the app was launched with a url. Feel free to add additional processing here,
        // but if you want the App API to support tracking app url opens, make sure to keep this call
        return ApplicationDelegateProxy.shared.application(app, open: url, options: options)
    }

    func application(_ application: UIApplication, continue userActivity: NSUserActivity, restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void) -> Bool {
        // A resort tapped in Spotlight or Siri Suggestions.
        if userActivity.activityType == SnowWayPlugin.resortActivity, let path = userActivity.userInfo?["path"] as? String {
            SnowWayViewController.open(path: path)
            return true
        }
        if userActivity.activityType == CSSearchableItemActionType,
           let id = userActivity.userInfo?[CSSearchableItemActivityIdentifier] as? String, id.hasPrefix("resort-") {
            SnowWayViewController.open(path: "/resorts/" + id.dropFirst("resort-".count))
            return true
        }
        // Universal links: a snowway.app crew or resort link tapped in Messages, Mail or Notes opens here.
        if userActivity.activityType == NSUserActivityTypeBrowsingWeb, let url = userActivity.webpageURL,
           let host = url.host, host == "snowway.app" || host.hasSuffix(".snowway.app") {
            var path = url.path.isEmpty ? "/" : url.path
            if let query = url.query, !query.isEmpty { path += "?" + query }
            SnowWayViewController.open(path: path)
            return true
        }
        // Called when the app was launched with an activity, including Universal Links.
        // Feel free to add additional processing here, but if you want the App API to support
        // tracking app url opens, make sure to keep this call
        return ApplicationDelegateProxy.shared.application(application, continue: userActivity, restorationHandler: restorationHandler)
    }

}

// Notifications: shown as a banner while the app is open, and a tap opens its page in the app. A powder alert opens
// the resort's forecast; "Places to stay" opens the lodging page.
final class PushRouter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = PushRouter()

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .list])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        let action = response.actionIdentifier
        let url = (action == "stay" ? info["stay_url"] as? String : nil) ?? info["url"] as? String
        if action != UNNotificationDismissActionIdentifier, let path = Self.path(url) {
            let kind = action == UNNotificationDefaultActionIdentifier ? "tap" : action
            Task { @MainActor in
                Analytics.capture("push_opened", ["action": kind, "url": path])
                AppShell.route(path)
                // A powder alert opened its resort: if they're still reading it 10 seconds later, a good moment to ask.
                if kind == "tap", path.hasPrefix("/resorts/") {
                    let slug = String(path.dropFirst("/resorts/".count).prefix { $0 != "?" && $0 != "#" })
                    AppReview.ask(from: "alert_open", after: 10) { NativeRouter.shared.powderPath.last == slug }
                }
            }
        }
        completionHandler()
    }

    // "/resorts/mt-baker?utm_..." or a full snowway.app link, as an app path.
    static func path(_ url: String?) -> String? {
        guard let url, !url.isEmpty else { return nil }
        if url.hasPrefix("/") { return url }
        guard let u = URL(string: url), let host = u.host, host == "snowway.app" || host.hasSuffix(".snowway.app") else { return nil }
        var path = u.path.isEmpty ? "/" : u.path
        if let q = u.query, !q.isEmpty { path += "?" + q }
        return path
    }
}
