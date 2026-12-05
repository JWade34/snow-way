import Foundation

// Reads snowway.app's small app feed (/api/app/...). Shared by the app (Siri, Shortcuts) and the widgets.
enum SnowWayAPI {
    // Debug builds can point at a local server for previews: launch with SNOWWAY_BASE=http://localhost:3200.
    static let base: URL = {
        #if DEBUG
        if let value = ProcessInfo.processInfo.environment["SNOWWAY_BASE"], let url = URL(string: value) { return url }
        // A test build opened from the Home Screen (no launch settings): use the same server as its web pages.
        if let file = Bundle.main.url(forResource: "capacitor.config", withExtension: "json"),
           let data = try? Data(contentsOf: file),
           let config = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let server = (config["server"] as? [String: Any])?["url"] as? String,
           let parts = URLComponents(string: server), let host = parts.host, !host.hasSuffix("snowway.app") {
            var root = URLComponents()
            root.scheme = parts.scheme; root.host = host; root.port = parts.port
            if let url = root.url { return url }
        }
        #endif
        return URL(string: "https://snowway.app")!
    }()
    static let passKey = "snowway.pass"
    // Shared by the Watch app and its complications, so the watch face follows the pass picked in the app.
    static let watchGroup = "group.app.snowway.watch"
    // iPhone app and its widgets share the pass here, so the widgets follow the pass picked in the app.
    static let phoneGroup = "group.app.snowway"

    // The pass picked on this iPhone (nil = every resort).
    static var savedPass: String? {
        let pass = UserDefaults(suiteName: phoneGroup)?.string(forKey: passKey) ?? UserDefaults.standard.string(forKey: passKey)
        return pass.flatMap { passNames[$0] == nil ? nil : $0 }
    }
    static let passNames = ["epic": "Epic", "ikon": "Ikon", "indy": "Indy", "mountain_collective": "Mountain Collective"]

    struct Resort: Codable, Hashable {
        let slug: String
        let name: String
        let region: String
        var next3DaysIn: Int?
        var next7DaysIn: Int?
        var tempF: Int?
        var miles: Int?
        var dailyIn: [Double]? // the next 7 days, today first (when asked for with daily: true)

        enum CodingKeys: String, CodingKey {
            case slug, name, region, miles
            case dailyIn = "daily_in"
            case next3DaysIn = "next_3_days_in"
            case next7DaysIn = "next_7_days_in"
            case tempF = "temp_f"
        }
    }

    private struct ResortList: Codable { let resorts: [Resort] }

    // pass: epic, ikon, indy, mountain_collective (nil = every resort). near: only resorts within `miles`.
    static func powder(limit: Int = 5, pass: String? = nil, near: (lat: Double, lng: Double)? = nil, miles: Int = 300, daily: Bool = false) async throws -> [Resort] {
        var path = "/api/app/powder?limit=\(limit)\(daily ? "&daily=1" : "")"
        if let pass, passNames[pass] != nil { path += "&pass=\(pass)" }
        if let near { path += "&lat=\(near.lat)&lng=\(near.lng)&miles=\(miles)" }
        return try await get(path, as: ResortList.self).resorts
    }

    static func search(_ query: String) async throws -> [Resort] {
        let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return try await get("/api/app/resorts?q=\(q)", as: ResortList.self).resorts
    }

    static func resorts(slugs: [String]) async throws -> [Resort] {
        try await get("/api/app/resorts?slugs=\(slugs.joined(separator: ","))", as: ResortList.self).resorts
    }

    static func resort(_ slug: String) async throws -> Resort {
        try await get("/api/app/resorts/\(slug)", as: Resort.self)
    }

    static func pageURL(_ path: String) -> URL {
        var parts = URLComponents(url: base.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        parts.queryItems = [URLQueryItem(name: "utm_source", value: "ios_app"), URLQueryItem(name: "utm_medium", value: "app")]
        return parts.url!
    }

    // The Watch reaches the internet through the iPhone over Bluetooth, which can take a while,
    // so it waits for a connection and allows more time than the phone does.
    private static let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.waitsForConnectivity = true
        #if os(watchOS)
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 45
        #else
        config.timeoutIntervalForRequest = 10
        config.timeoutIntervalForResource = 20
        #endif
        return URLSession(configuration: config)
    }()

    private static func get<T: Decodable>(_ path: String, as type: T.Type) async throws -> T {
        var request = URLRequest(url: URL(string: path, relativeTo: base)!)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(T.self, from: data)
    }
}

extension SnowWayAPI.Resort {
    // The same sky the app shows: storm, snow, or bluebird.
    var skyName: String {
        let three = next3DaysIn ?? 0, week = next7DaysIn ?? 0
        if three >= 8 || week >= 18 { return "storm" }
        return week > 0 ? "snow" : "bluebird"
    }

    // "12 inches in the next 3 days, 20 this week" in words Siri reads naturally.
    var spokenForecast: String {
        let three = next3DaysIn ?? 0, week = next7DaysIn ?? 0
        if week == 0 { return "\(name) has no new snow in the forecast this week." }
        let threeText = three > 0 ? "\(three) \(three == 1 ? "inch" : "inches") in the next 3 days and " : ""
        return "\(name) is forecast to get \(threeText)\(week) \(week == 1 ? "inch" : "inches") in the next 7 days."
    }
}
