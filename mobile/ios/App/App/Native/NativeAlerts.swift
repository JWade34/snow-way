import Foundation
import UIKit
import UserNotifications

// Powder alerts from the native screens: asks iOS for permission, gets this phone's push token, and saves the alert
// on snowway.app (the same /push_subscriptions endpoint the website uses, with the native header).
@MainActor
enum NativeAlerts {
    struct Alert: Decodable { let resortId: Int?; let crewToken: String?
        enum CodingKeys: String, CodingKey { case resortId = "resort_id"; case crewToken = "crew_token" } }
    private struct Status: Decodable { let alerts: [Alert] }

    static var token: String? { UserDefaults.standard.string(forKey: StormActivityManager.deviceTokenKey) }

    static func permission() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    // Asks once (iOS only shows its prompt the first time), then waits up to 10 seconds for the push token.
    static func ensureToken() async -> String? {
        let center = UNUserNotificationCenter.current()
        let status = await permission()
        if status == .denied { return nil }
        if status == .notDetermined {
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
            if !granted { return nil }
        }
        if let token { return token }
        UIApplication.shared.registerForRemoteNotifications()
        for _ in 0..<20 {
            try? await Task.sleep(for: .milliseconds(500))
            if let token { return token }
        }
        return nil
    }

    // resortId nil and crewToken nil = "biggest storms anywhere".
    // threshold and overnight (Plus): left out, the server keeps what the alert already had.
    static func enable(resortId: Int?, crewToken: String? = nil, threshold: Int? = nil, overnight: Bool? = nil) async -> Bool {
        guard let token = await ensureToken() else { return false }
        var body: [String: Any] = ["platform": "ios", "subscription": ["endpoint": token], "page_path": "/native", "standalone": false]
        if let resortId { body["resort_id"] = resortId }
        if let crewToken { body["crew_token"] = crewToken }
        if let threshold { body["threshold_inches"] = threshold }
        if let overnight { body["overnight"] = overnight }
        let ok = await send("POST", body)
        if ok { AppShell.rememberAlert(token: token, resortId: resortId, crewToken: crewToken) }
        // A new powder alert someone just turned on (not a Plus tweak, not a crew's automatic one): a good moment to ask for a rating.
        if ok, crewToken == nil, threshold == nil, overnight == nil { await MainActor.run { AppReview.ask(from: "alert_on", after: 2) } }
        // The first alert anyone turns on also turns on the Thursday Powder Report: once a week, useful, easy to switch
        // off on the Alerts tab. Gear sales stay off until someone chooses them (Apple: no promotions without opt-in).
        if ok, !UserDefaults.standard.bool(forKey: "snowway.alertDefaultsApplied") {
            UserDefaults.standard.set(true, forKey: "snowway.alertDefaultsApplied")
            _ = await set("weekly", on: true)
        }
        return ok
    }

    static func disable(resortId: Int?, crewToken: String? = nil) async -> Bool {
        guard let token else { return false }
        var body: [String: Any] = ["endpoint": token]
        if let resortId { body["resort_id"] = resortId }
        if let crewToken { body["crew_token"] = crewToken }
        return await send("DELETE", body)
    }

    // What this phone already follows.
    static func current() async -> [Alert] {
        guard let token else { return [] }
        var request = request("PATCH", path: "/push_subscriptions/settings")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["endpoint": token])
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let status = try? JSONDecoder().decode(Status.self, from: data) else { return [] }
        return status.alerts
    }

    private static func send(_ method: String, _ body: [String: Any]) async -> Bool {
        var request = request(method, path: "/push_subscriptions")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        guard let (_, response) = try? await URLSession.shared.data(for: request) else { return false }
        return (200..<300).contains((response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    private static func request(_ method: String, path: String) -> URLRequest {
        var parts = URLComponents(url: SnowWayAPI.base, resolvingAgainstBaseURL: false)!
        parts.path = path
        var request = URLRequest(url: parts.url!, timeoutInterval: 15)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("1", forHTTPHeaderField: "X-SnowWay-Native")
        return request
    }
}

// MARK: - The native Alerts tab (2.0): everything this phone gets, the inbox, and the website kept in sync.

extension NativeAlerts {
    struct Followed: Codable, Identifiable, Hashable {
        let resortId: Int?
        let crewToken: String?
        let thresholdInches: Int?
        var overnight: Bool? = nil // the 5 AM overnight total (Plus)
        let label: String
        var id: String { crewToken.map { "crew:\($0)" } ?? "resort:\(resortId.map(String.init) ?? "all")" }
        var isAnywhere: Bool { resortId == nil && crewToken == nil }
        enum CodingKeys: String, CodingKey {
            case label
            case resortId = "resort_id"
            case crewToken = "crew_token"
            case thresholdInches = "threshold_inches"
            case overnight
        }
    }

    struct Settings: Codable {
        let deals: Bool
        let weekly: Bool
        let alerts: [Followed]
        static let none = Settings(deals: false, weekly: false, alerts: [])
    }

    struct InboxItem: Codable, Identifiable, Hashable {
        let id: Int
        let title: String
        let body: String?
        let url: String?
        let at: String
        let seen: Bool
        var date: Date? { NativeAPI.parseStamp(at) }
    }

    // What this phone gets: every alert it follows, plus the weekly report and gear sales switches.
    // nil means the server couldn't be reached (so the screen can say so instead of showing "nothing on").
    static func settings() async -> Settings? {
        guard let token else { return Settings.none }
        var request = request("PATCH", path: "/push_subscriptions/settings")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["endpoint": token])
        guard let (data, response) = try? await URLSession.shared.data(for: request) else { return nil }
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        if code == 404 { return Settings.none } // no alerts yet
        guard code == 200 else { return nil }
        let s = try? JSONDecoder().decode(Settings.self, from: data)
        if let s { resortAlertCount = s.alerts.filter { $0.resortId != nil }.count }
        return s
    }

    // Free: alerts for 3 resorts. Plus: every resort you follow. (Counted on the phone, from the last settings.)
    static let freeResortAlerts = 3
    static var resortAlertCount: Int {
        get { UserDefaults.standard.integer(forKey: "snowway.resortAlertCount") }
        set { UserDefaults.standard.set(newValue, forKey: "snowway.resortAlertCount") }
    }
    @MainActor static var canAddResortAlert: Bool { PlusStore.shared.isActive || resortAlertCount < freeResortAlerts }

    // The Thursday Powder Report ("weekly") or gear sales ("deals"), for every alert this phone follows.
    static func set(_ setting: String, on: Bool) async -> Bool {
        guard let token else { return false }
        var request = request("PATCH", path: "/push_subscriptions/settings")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["endpoint": token, setting: on])
        guard let (_, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return false }
        syncWeb(on ? "localStorage.setItem('snowway_push_\(setting)','1')" : "localStorage.removeItem('snowway_push_\(setting)')")
        return true
    }

    // Turns one off and tells the website, so its own buttons stop showing "on".
    static func turnOff(_ alert: Followed) async -> Bool {
        let ok = await disable(resortId: alert.resortId, crewToken: alert.crewToken)
        if ok {
            let key = alert.crewToken.map { "snowway_push:crew:\($0)" } ?? "snowway_push:\(alert.resortId.map(String.init) ?? "all")"
            syncWeb("localStorage.removeItem('\(key)')")
        }
        return ok
    }

    // The notifications this phone got in the last 14 days, newest first.
    // nil: couldn't ask (keep the list on screen), not "no alerts".
    static func inbox() async -> [InboxItem]? {
        struct Box: Decodable { let items: [InboxItem] }
        guard let token else { return [] }
        var request = request("POST", path: "/app_notifications")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["endpoint": token])
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return (try? JSONDecoder().decode(Box.self, from: data))?.items
    }

    // ids nil: every alert. The app icon's number goes either way (the list is open).
    static func markSeen(ids: [Int]? = nil) async {
        guard let token else { return }
        var request = request("POST", path: "/app_notifications/seen")
        var body: [String: Any] = ["endpoint": token]
        if let ids { body["ids"] = ids }
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        _ = try? await URLSession.shared.data(for: request)
        try? await UNUserNotificationCenter.current().setBadgeCount(0)
    }

    // Removes alerts from the list (ids nil: all of them). Settings don't change.
    static func clear(ids: [Int]?) async {
        guard let token else { return }
        var request = request("POST", path: "/app_notifications/clear")
        var body: [String: Any] = ["endpoint": token]
        if let ids { body["ids"] = ids }
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        _ = try? await URLSession.shared.data(for: request)
    }

    // The pass, shared with the website (it reads snowway_pass), Siri and the widgets.
    static func savePass(_ pass: PassChoice) {
        pass.save()
        syncWeb("localStorage.setItem('snowway_pass','\(pass.apiValue ?? "none")')")
    }

    private static func syncWeb(_ js: String) {
        AppShell.current?.web.webView?.evaluateJavaScript("try{\(js)}catch(e){}")
    }
}
