import Capacitor
import CoreSpotlight
import StoreKit
import UIKit
import UserNotifications
import WidgetKit

// Native features the website asks for through window.snowwayApp.native(...) in pwa.js.
@objc(SnowWayPlugin)
public class SnowWayPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "SnowWayPlugin"
    public let jsName = "SnowWay"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "clearBadge", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestReview", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "viewedResort", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "storefront", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "setPass", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "apnsToken", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "shareImage", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openNative", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openPage", returnType: CAPPluginReturnPromise)
    ]

    // 2.0: a web page asks for a native screen (a resort forecast link tapped inside Crew, Plan or Alerts).
    @objc func openNative(_ call: CAPPluginCall) {
        let path = call.getString("path") ?? ""
        DispatchQueue.main.async { AppShell.route(path) }
        call.resolve()
    }

    // 2.0: a SnowWay link tapped on a web page opens as its own screen, so back goes one page at a time.
    @objc func openPage(_ call: CAPPluginCall) {
        let path = call.getString("path") ?? ""
        DispatchQueue.main.async {
            let page = self.bridge?.webView?.url // read on the main thread (Capacitor calls plugins on its own queue)
            guard path.hasPrefix("/"), let url = URL(string: SnowWayAPI.base.absoluteString + path) else { return }
            if !AppShell.openTappedLink(url, from: page) { AppShell.current?.web.load(path: path) }
        }
        call.resolve()
    }

    static let resortActivity = "app.snowway.resort"
    private var activity: NSUserActivity?

    // The App Store country this copy came from ("USA"). Tip links show only on the US storefront.
    @objc func storefront(_ call: CAPPluginCall) {
        Task {
            let code = await Storefront.current?.countryCode
            call.resolve(["countryCode": code ?? ""])
        }
    }

    // The visitor's ski pass (epic, ikon, indy, mountain_collective, none). Siri's answers filter to it.
    @objc func setPass(_ call: CAPPluginCall) {
        let pass = call.getString("pass")
        UserDefaults.standard.set(pass, forKey: SnowWayAPI.passKey)
        UserDefaults(suiteName: SnowWayAPI.phoneGroup)?.set(pass, forKey: SnowWayAPI.passKey)
        WidgetCenter.shared.reloadAllTimelines() // widgets switch to the new pass right away
        DispatchQueue.main.async { NotificationCenter.default.post(name: .snowWayPassChanged, object: pass) }
        call.resolve()
    }

    // The APNs device token AppDelegate saved (hex). Backup for the web page if Capacitor's "registration" event is missed.
    @objc func apnsToken(_ call: CAPPluginCall) {
        call.resolve(["token": UserDefaults.standard.string(forKey: StormActivityManager.deviceTokenKey) ?? ""])
    }

    @objc func clearBadge(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            if #available(iOS 16.0, *) {
                UNUserNotificationCenter.current().setBadgeCount(0)
            } else {
                UIApplication.shared.applicationIconBadgeNumber = 0
            }
        }
        call.resolve()
    }

    // Asks for an App Store rating at a happy moment. Apple decides whether to show it (at most 3 times a year)
    // and never in TestFlight builds. Waits for the 3rd app session, so brand new users aren't asked.
    @objc func requestReview(_ call: CAPPluginCall) {
        let defaults = UserDefaults.standard
        let sessions = defaults.integer(forKey: "snowway.sessions")
        let lastAsked = defaults.double(forKey: "snowway.reviewAskedAt")
        guard sessions >= 3, Date().timeIntervalSince1970 - lastAsked > 60 * 60 * 24 * 120 else { return call.resolve() }
        DispatchQueue.main.async {
            if let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
                defaults.set(Date().timeIntervalSince1970, forKey: "snowway.reviewAskedAt")
                SKStoreReviewController.requestReview(in: scene)
            }
            call.resolve()
        }
    }

    // A resort page was opened. Tells iOS, so Spotlight search finds the resort and Siri Suggestions can offer it.
    // Refreshes the widgets too, so they pick up new forecasts.
    @objc func viewedResort(_ call: CAPPluginCall) {
        guard let slug = call.getString("slug"), let name = call.getString("name") else { return call.reject("slug and name required") }
        DispatchQueue.main.async {
            let a = NSUserActivity(activityType: Self.resortActivity)
            a.title = "\(name) snow forecast"
            a.userInfo = ["path": "/resorts/\(slug)"]
            a.webpageURL = URL(string: "https://snowway.app/resorts/\(slug)")
            a.isEligibleForSearch = true
            a.isEligibleForPrediction = true
            a.persistentIdentifier = "resort-\(slug)"
            a.keywords = [name, "snow", "forecast", "powder", "ski"]
            let attributes = CSSearchableItemAttributeSet(contentType: .content)
            attributes.contentDescription = "Snow forecast, weather and powder alerts for \(name)."
            a.contentAttributeSet = attributes
            self.activity = a
            a.becomeCurrent()
            WidgetCenter.shared.reloadAllTimelines()
            call.resolve()
        }
    }

    // "Share this storm": the iPhone share sheet with the picture itself (Messages, Instagram, Save Image) plus the
    // message and link. The web view can't always hand iOS a picture, so the app downloads and shares it natively.
    @objc func shareImage(_ call: CAPPluginCall) {
        guard let raw = call.getString("url"), let url = URL(string: raw, relativeTo: URL(string: "https://snowway.app")!)?.absoluteURL,
              url.host == "snowway.app" else { return call.reject("snowway.app image url required") }
        let text = call.getString("text") ?? ""
        URLSession.shared.dataTask(with: url) { data, response, _ in
            guard let data, (response as? HTTPURLResponse)?.statusCode == 200, let image = UIImage(data: data) else {
                return call.reject("image download failed")
            }
            DispatchQueue.main.async {
                guard let presenter = self.bridge?.viewController else { return call.reject("no screen") }
                let sheet = UIActivityViewController(activityItems: text.isEmpty ? [image] : [image, text], applicationActivities: nil)
                sheet.popoverPresentationController?.sourceView = presenter.view
                sheet.popoverPresentationController?.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 0, height: 0)
                sheet.completionWithItemsHandler = { _, completed, _, _ in call.resolve(["shared": completed]) }
                presenter.present(sheet, animated: true)
            }
        }.resume()
    }
}
