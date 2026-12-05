import Foundation
import Observation
import WidgetKit

// Data for the native screens, from snowway.app's /api/app feed (the same numbers every resort page shows).

struct PowderRow: Codable, Identifiable, Hashable {
    let slug: String
    let name: String
    let region: String
    var next3DaysIn: Int?
    var next7DaysIn: Int?
    var tempF: Int?
    var miles: Int?
    var dailyIn: [Double]?
    var lat: Double?
    var lng: Double?

    var id: String { slug }
    var week: Int { next7DaysIn ?? 0 }
    var three: Int { next3DaysIn ?? 0 }
    var mood: SkyMood { SkyMood.of(week: week, three: three, todaySnow: dailyIn?.first ?? 0, todaySky: nil) }

    enum CodingKeys: String, CodingKey {
        case slug, name, region, miles, lat, lng
        case next3DaysIn = "next_3_days_in"
        case next7DaysIn = "next_7_days_in"
        case tempF = "temp_f"
        case dailyIn = "daily_in"
    }
}

struct PowderFeed: Codable {
    let resorts: [PowderRow]
    let updatedAt: String?
    enum CodingKeys: String, CodingKey { case resorts; case updatedAt = "updated_at" }
}

struct ResortForecast: Codable, Hashable {
    struct Day: Codable, Hashable, Identifiable {
        let date: String
        let snowIn: Double
        let summitIn: Double?
        let highF: Int?
        let lowF: Int?
        let windMph: Int?
        let sky: String?

        var id: String { date }
        var day: Date { NativeAPI.dayFormatter.date(from: date) ?? .now }

        enum CodingKeys: String, CodingKey {
            case date, sky
            case snowIn = "snow_in"
            case summitIn = "summit_in"
            case highF = "high_f"
            case lowF = "low_f"
            case windMph = "wind_mph"
        }
    }

    let id: Int?
    let slug: String
    let name: String
    let region: String
    let next3DaysIn: Int?
    let next7DaysIn: Int?
    let next14DaysIn: Int?
    let last48hIn: Int?
    let tempF: Int?
    let passes: [String]
    let status: String?
    let summitFt: Int?
    let midFt: Int?
    let verticalFt: Int?
    let airport: String?
    let updatedAt: String?
    let snowStartsAt: String?
    let snowingNow: Bool?
    let days: [Day]

    enum CodingKeys: String, CodingKey {
        case id, slug, name, region, passes, status, airport, days
        case next3DaysIn = "next_3_days_in"
        case next7DaysIn = "next_7_days_in"
        case next14DaysIn = "next_14_days_in"
        case last48hIn = "last_48h_in"
        case tempF = "temp_f"
        case summitFt = "summit_ft"
        case midFt = "mid_ft"
        case verticalFt = "vertical_ft"
        case updatedAt = "updated_at"
        case snowStartsAt = "snow_starts_at"
        case snowingNow = "snowing_now"
    }

    var hasSummit: Bool { days.contains { ($0.summitIn ?? 0) > 0 } }
    var startsAt: Date? { snowStartsAt.flatMap(NativeAPI.parseStamp) }

    func snowDays(summit: Bool) -> [SnowDay] {
        days.map { SnowDay(date: $0.day, inches: summit ? ($0.summitIn ?? $0.snowIn) : $0.snowIn) }
    }

    var mood: SkyMood {
        SkyMood.of(week: next7DaysIn ?? 0, three: next3DaysIn ?? 0, todaySnow: days.first?.snowIn ?? 0, todaySky: days.first?.sky)
    }
}

enum NativeAPI {
    // Debug builds can point at a local server: SNOWWAY_BASE=http://localhost:3200 (see mobile/README.md).
    static var base: URL { SnowWayAPI.base }

    static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func parseStamp(_ s: String?) -> Date? {
        guard let s else { return nil }
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = f.date(from: s) { return d }
        f.formatOptions = [.withInternetDateTime]
        return f.date(from: s)
    }

    static func powder(pass: String?, near: (lat: Double, lng: Double)? = nil, limit: Int = 40, map: Bool = false) async throws -> PowderFeed {
        var items = [URLQueryItem(name: "limit", value: String(limit)), URLQueryItem(name: "daily", value: "1")]
        if map { items.append(URLQueryItem(name: "map", value: "1")) }
        if let pass { items.append(URLQueryItem(name: "pass", value: pass)) }
        if let near {
            items += [URLQueryItem(name: "lat", value: String(near.lat)), URLQueryItem(name: "lng", value: String(near.lng)), URLQueryItem(name: "miles", value: "300")]
        }
        return try await get("/api/app/powder", items, as: PowderFeed.self)
    }

    static func forecast(_ slug: String) async throws -> ResortForecast {
        try await get("/api/app/resorts/\(slug)/forecast", [], as: ResortForecast.self)
    }

    static func search(_ query: String) async throws -> [PowderRow] {
        struct List: Codable { let resorts: [PowderRow] }
        return try await get("/api/app/resorts", [URLQueryItem(name: "q", value: query)], as: List.self).resorts
    }

    // A snowway.app page with the app's utm tags, for links that leave the native screens.
    static func page(_ path: String) -> URL {
        var parts = URLComponents(url: base, resolvingAgainstBaseURL: false)!
        parts.path = path
        parts.queryItems = [URLQueryItem(name: "utm_source", value: "ios_app"), URLQueryItem(name: "utm_medium", value: "app")]
        return parts.url!
    }

    // The public link people share (always snowway.app, never a local server).
    static func shareURL(_ path: String) -> URL { URL(string: "https://snowway.app" + path)! }

    private static func get<T: Decodable>(_ path: String, _ items: [URLQueryItem], as: T.Type) async throws -> T {
        var parts = URLComponents(url: base, resolvingAgainstBaseURL: false)!
        parts.path = path
        if !items.isEmpty { parts.queryItems = items }
        var request = URLRequest(url: parts.url!, timeoutInterval: 15)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        #if DEBUG
        // Screenshots of the loading placeholders: SNOWWAY_DELAY=3 waits 3 seconds before each request.
        if let wait = ProcessInfo.processInfo.environment["SNOWWAY_DELAY"].flatMap(Double.init) { try? await Task.sleep(for: .seconds(wait)) }
        #endif
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(T.self, from: data)
    }
}

// The pass filter, shared with the website (SnowWayPlugin.setPass), Siri and the widgets.
enum PassChoice: String, CaseIterable, Identifiable {
    case all, epic, ikon, indy, mountainCollective = "mountain_collective"
    var id: String { rawValue }
    var label: String {
        switch self {
        case .all: "All resorts"
        case .epic: "Epic"
        case .ikon: "Ikon"
        case .indy: "Indy"
        case .mountainCollective: "Mountain Collective"
        }
    }
    var apiValue: String? { self == .all ? nil : rawValue }

    static var saved: PassChoice { SnowWayAPI.savedPass.flatMap(PassChoice.init(rawValue:)) ?? .all }

    func save() {
        let value = apiValue ?? "none"
        UserDefaults.standard.set(value, forKey: SnowWayAPI.passKey)
        UserDefaults(suiteName: SnowWayAPI.phoneGroup)?.set(value, forKey: SnowWayAPI.passKey)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

// The rows the lists already have, so a resort's screen can show its name, number and sky the moment it opens.
@MainActor
enum SeenRows {
    static var bySlug: [String: PowderRow] = [:]
    static func remember(_ rows: [PowderRow]) { for r in rows { bySlug[r.slug] = r } }
}

@MainActor @Observable
final class PowderStore {
    enum Phase: Equatable { case loading, loaded, failed }

    var pass: PassChoice = .saved
    var rows: [PowderRow] = []
    var phase: Phase = .loading
    var updatedAt: Date?

    func load() async {
        if rows.isEmpty { phase = .loading }
        do {
            let feed = try await NativeAPI.powder(pass: pass.apiValue)
            rows = feed.resorts
            SeenRows.remember(rows)
            updatedAt = NativeAPI.parseStamp(feed.updatedAt)
            phase = .loaded
        } catch {
            if rows.isEmpty { phase = .failed }
        }
    }

    func choose(_ choice: PassChoice) async {
        guard choice != pass else { return }
        pass = choice
        choice.save()
        rows = []
        await load()
    }
}

extension Int {
    // 14 -> 14″ (the inch mark the site uses).
    var inches: String { "\(self)″" }
}

extension Double {
    var inchesText: String {
        if self <= 0 { return "0″" }
        return self < 1 ? String(format: "%.1f″", self) : "\(Int(self.rounded()))″"
    }
}
