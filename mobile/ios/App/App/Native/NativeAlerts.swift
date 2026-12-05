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
    static func enable(resortId: Int?, crewToken: String? = nil) async -> Bool {
        guard let token = await ensureToken() else { return false }
        var body: [String: Any] = ["platform": "ios", "subscription": ["endpoint": token], "page_path": "/native", "standalone": false]
        if let resortId { body["resort_id"] = resortId }
        if let crewToken { body["crew_token"] = crewToken }
        let ok = await send("POST", body)
        if ok { AppShell.rememberAlert(token: token, resortId: resortId, crewToken: crewToken) }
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
