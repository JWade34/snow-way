import WebKit
import Foundation
import Network
import UIKit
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
    let stormStay: StormStay?
    let days: [Day]
    let report: Report? // missing from copies saved before 2.0's snow report
    let gear: Gear?     // missing from copies saved before 2.1
    let hours: [Hour]?

    // The snow report tiles: new snow, snow on the ground at one station, right now, and the resort's own pages.
    struct Report: Codable, Hashable {
        let last24hIn: Double?
        let last7DaysIn: Double?
        let depthIn: Int?
        let depthStation: String?
        let season: String?
        let windMph: Int?
        let sky: String?
        let baseFt: Int?
        let officialUrl: String?
        let webcamsPath: String?
        let trailMapPath: String?
        let webcamsUrl: String?  // the resort's own webcams page (2.1)
        let trailMapUrl: String? // the resort's own trail map (2.1)
        enum CodingKeys: String, CodingKey {
            case season, sky
            case last24hIn = "last_24h_in", last7DaysIn = "last_7_days_in", depthIn = "depth_in", depthStation = "depth_station"
            case windMph = "wind_mph", baseFt = "base_ft", officialUrl = "official_url", webcamsPath = "webcams_path", trailMapPath = "trail_map_path"
            case webcamsUrl = "webcams_url", trailMapUrl = "trail_map_url"
        }
    }

    // This week's gear, matched to the forecast: a storm, a cold week, or a bright dry one.
    struct Gear: Codable, Hashable {
        struct Item: Codable, Hashable { let label: String; let url: String }
        struct Guide: Codable, Hashable { let label: String; let path: String }
        struct GearSet: Codable, Hashable { let title: String; let items: [Item]; let guide: Guide? }
        let note: String
        let sets: [GearSet]
    }

    // Three hours at mid-mountain. "at" is when the block starts (so passed blocks drop off), "t" the resort's clock.
    struct Hour: Codable, Hashable, Identifiable {
        let at: Int
        let t: String
        let tempF: Int?
        let snowIn: Double
        let rain: Bool
        let windMph: Int?
        let sky: String?
        var id: Int { at }
        var date: Date { Date(timeIntervalSince1970: TimeInterval(at)) }
        // "2026-12-05T14:00" read as the resort's own clock: "2 PM", and the day it falls on.
        var local: Date? { Hour.localFormatter.date(from: t) }
        var timeLabel: String { local.map { Hour.label("h a", $0) } ?? "" }  // "2 PM"
        var weekday: String { local.map { Hour.label("EEE", $0) } ?? "" }    // "Sat"
        private static func label(_ format: String, _ date: Date) -> String {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US")
            f.timeZone = TimeZone(identifier: "UTC") // t is already the resort's clock
            f.dateFormat = format
            return f.string(from: date)
        }
        static let localFormatter: DateFormatter = {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.timeZone = TimeZone(identifier: "UTC")
            f.dateFormat = "yyyy-MM-dd'T'HH:mm"
            return f
        }()
        enum CodingKeys: String, CodingKey { case at, t, rain, sky; case tempF = "temp_f", snowIn = "snow_in", windMph = "wind_mph" }
    }

    // The blocks still ahead (the feed is cached for the day, so the phone drops the ones that have passed).
    var hoursAhead: [Hour] {
        let now = Date.now.timeIntervalSince1970
        return (hours ?? []).filter { TimeInterval($0.at) + 3 * 3600 > now }
    }

    // The lodging window around the biggest snow day (the same dates the places-to-stay page uses).
    struct StormStay: Codable, Hashable { let peak: String; let checkin: String; let checkout: String }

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
        case stormStay = "storm_stay"
        case report, hours, gear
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

// Requests that carry the crew cookies by hand: a redirect to another host never takes them along.
final class SameHostCookies: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        var next = request
        if request.url?.host != task.originalRequest?.url?.host { next.setValue(nil, forHTTPHeaderField: "Cookie") }
        completionHandler(next)
    }
}

enum NativeAPI {
    // The app's own requests to snowway.app (shared cache and settings, plus the redirect rule above).
    static let session = URLSession(configuration: .default, delegate: SameHostCookies(), delegateQueue: nil)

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

    static func powder(pass: String?, near: (lat: Double, lng: Double)? = nil, nearest: Bool = false, limit: Int = 40, map: Bool = false, saveAs: String? = nil, force: Bool = false) async throws -> PowderFeed {
        var items = [URLQueryItem(name: "limit", value: String(limit)), URLQueryItem(name: "daily", value: "1")]
        if map { items.append(URLQueryItem(name: "map", value: "1")) }
        if nearest { items.append(URLQueryItem(name: "nearest", value: "1")) }
        if let pass { items.append(URLQueryItem(name: "pass", value: pass)) }
        if let near {
            items += [URLQueryItem(name: "lat", value: String(near.lat)), URLQueryItem(name: "lng", value: String(near.lng)), URLQueryItem(name: "miles", value: "300")]
        }
        return try await get("/api/app/powder", items, as: PowderFeed.self, saveAs: saveAs, force: force)
    }

    static func forecast(_ slug: String, force: Bool = false) async throws -> ResortForecast {
        try await get("/api/app/resorts/\(slug)/forecast", [], as: ResortForecast.self, saveAs: "forecast-\(slug)", force: force)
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

    // Every native screen's request. With saveAs, the answer is kept on the phone and shown instantly next time:
    // until the server's next forecast refresh is due there's no request at all, and after that the app asks
    // "anything new since this version?" (a 304 with no body when nothing changed). force skips the wait
    // (pull to refresh). A phone drops requests all the time, so each request tries 3 times.
    static func get<T: Decodable>(_ path: String, _ items: [URLQueryItem], as: T.Type, saveAs: String? = nil, force: Bool = false) async throws -> T {
        if let saveAs, !force, let meta = SavedCopy.meta(saveAs), let next = meta.next, next > .now,
           let saved = SavedCopy.read(T.self, saveAs) {
            return saved // still current: the forecast hasn't refreshed since this copy
        }
        var parts = URLComponents(url: base, resolvingAgainstBaseURL: false)!
        parts.path = path
        if !items.isEmpty { parts.queryItems = items }
        var request = URLRequest(url: parts.url!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        // "Anything new?" only when the copy on the phone can still be read (an app update can change its shape).
        if let saveAs, let etag = SavedCopy.meta(saveAs)?.etag, SavedCopy.read(T.self, saveAs) != nil { request.setValue(etag, forHTTPHeaderField: "If-None-Match") }
        #if DEBUG
        // Screenshots of the loading placeholders: SNOWWAY_DELAY=3 waits 3 seconds before each request.
        if let wait = ProcessInfo.processInfo.environment["SNOWWAY_DELAY"].flatMap(Double.init) { try? await Task.sleep(for: .seconds(wait)) }
        #endif
        let (data, response) = try await fetchResponse(request)
        let next = (response.value(forHTTPHeaderField: "X-SnowWay-Next-Refresh")).flatMap(parseStamp)
        if response.statusCode == 304, let saveAs {
            if let saved = SavedCopy.read(T.self, saveAs) {
                SavedCopy.touch(saveAs, next: next)
                return saved
            }
            SavedCopy.remove(saveAs) // unreadable copy: ask again for the whole answer
            return try await get(path, items, as: T.self, saveAs: saveAs, force: true)
        }
        let value = try JSONDecoder().decode(T.self, from: data)
        if let saveAs { SavedCopy.write(data, as: saveAs, etag: response.value(forHTTPHeaderField: "ETag"), next: next) }
        return value
    }

    // The app keeps one cookie jar, the web view's. Requests that carry crew cookies turn off URLSession's own jar
    // (httpShouldHandleCookies = false), so the cookies a reply sets are copied over here instead.
    static func adoptCookies(from response: HTTPURLResponse) async {
        guard let url = response.url, url.host == base.host else { return }
        let fields = response.allHeaderFields.reduce(into: [String: String]()) { $0["\($1.key)"] = "\($1.value)" }
        let cookies = HTTPCookie.cookies(withResponseHeaderFields: fields, for: url)
        guard !cookies.isEmpty else { return }
        let store = await WKWebsiteDataStore.default().httpCookieStore
        for c in cookies { await store.setCookie(c) }
    }

    static func fetch(_ request: URLRequest) async throws -> Data { try await fetchResponse(request).0 }

    static func fetchResponse(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        var lastError: Error = URLError(.unknown)
        // Only reads retry on their own. An action (make a trip, answer, sign up) is sent once: a retry after a
        // timeout could do it twice. The person can tap again, and the server recognizes a repeat of the same tap.
        let reads = ["GET", "HEAD"].contains(request.httpMethod ?? "GET")
        let waits: [Double] = reads ? [0.0, 0.8, 2.0] : [0.0]
        for (attempt, wait) in waits.enumerated() {
            if attempt > 0 { try await Task.sleep(for: .seconds(wait)) }
            do {
                let (data, response) = try await NativeAPI.session.data(for: request)
                guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
                await adoptCookies(from: http) // crew cookies the server set go where the web view and crew screens read them
                if http.statusCode == 200 || http.statusCode == 304 { return (data, http) }
                lastError = URLError(.badServerResponse)
                if http.statusCode < 500 { break } // a real "no" from the server: trying again won't help
            } catch let error as URLError where error.code == .cancelled {
                throw error
            } catch {
                lastError = error
            }
        }
        throw lastError
    }
}

// The last good answer for each screen, kept on the phone (a few KB each, in the caches folder iOS can clear), so a
// screen opens with real data instead of a loading state, and works offline. Next to each: the server's version
// stamp and when its next forecast refresh is due.
enum SavedCopy {
    struct Meta: Codable { var etag: String?; var fetched: Date; var next: Date? }

    private static var folder: URL {
        let url = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("snowway-saved", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
    private static func file(_ name: String) -> URL { folder.appendingPathComponent(name + ".json") }
    private static func metaFile(_ name: String) -> URL { folder.appendingPathComponent(name + ".meta") }

    static func write(_ data: Data, as name: String, etag: String? = nil, next: Date? = nil) {
        try? data.write(to: file(name), options: .atomic)
        let meta = Meta(etag: etag, fetched: .now, next: next)
        if let m = try? JSONEncoder().encode(meta) { try? m.write(to: metaFile(name), options: .atomic) }
    }

    static func touch(_ name: String, next: Date?) {
        guard var m = meta(name) else { return }
        m.fetched = .now
        m.next = next ?? m.next
        if let data = try? JSONEncoder().encode(m) { try? data.write(to: metaFile(name), options: .atomic) }
    }

    static func remove(_ name: String) {
        try? FileManager.default.removeItem(at: file(name))
        try? FileManager.default.removeItem(at: metaFile(name))
    }

    static func exists(_ name: String) -> Bool { FileManager.default.fileExists(atPath: file(name).path) }

    static func meta(_ name: String) -> Meta? {
        guard let data = try? Data(contentsOf: metaFile(name)) else { return nil }
        return try? JSONDecoder().decode(Meta.self, from: data)
    }

    static func read<T: Decodable>(_ type: T.Type, _ name: String) -> T? {
        guard let data = try? Data(contentsOf: file(name)) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    // A safe file name for a request (a query can carry anything).
    static func key(_ prefix: String, _ items: [URLQueryItem]) -> String {
        let q = items.map { "\($0.name)=\($0.value ?? "")" }.joined(separator: "&")
        let safe = q.unicodeScalars.map { CharacterSet.alphanumerics.contains($0) ? String($0) : "_" }.joined()
        return prefix + "-" + String(safe.prefix(120))
    }
}

extension Notification.Name {
    // Posted when the phone gets a connection back, or the app comes back to the screen: screens that couldn't load try again.
    static let snowWayReconnect = Notification.Name("snowWayReconnect")
    // Opens the native "Start a crew" (a /crew/new link from a page, Siri or a notification).
    static let snowWayNewCrew = Notification.Name("snowWayNewCrew")
    // A trip was cancelled: Plan forgets it ("Open the trip" goes back to "Send to the crew") and reloads Your trips.
    static let snowWayTripsChanged = Notification.Name("snowWayTripsChanged")
    // The pass changed on one screen (or on the website): every screen ranks for the new one.
    static let snowWayPassChanged = Notification.Name("snowWayPassChanged")
    // The tab you're already on was tapped (object: its index): go back to its main screen, then scroll to the top.
    static let snowWayTabReselected = Notification.Name("snowWayTabReselected")
    // Plan for one crew (object: its token), from the crew screen.
    static let snowWayPlanCrew = Notification.Name("snowWayPlanCrew")
    // Plan a trip to one resort (object: its name), from the resort screen: Plan picks it and asks for the dates.
    static let snowWayPlanPlace = Notification.Name("snowWayPlanPlace")
}

// Watches the connection. Started once at launch.
@MainActor
enum Reconnect {
    private static let monitor = NWPathMonitor()
    private static var wasOnline = true
    private static var started = false

    static func start() {
        guard !started else { return }
        started = true
        monitor.pathUpdateHandler = { path in
            let online = path.status == .satisfied
            Task { @MainActor in
                if online && !wasOnline { NotificationCenter.default.post(name: .snowWayReconnect, object: nil) }
                wasOnline = online
            }
        }
        monitor.start(queue: DispatchQueue(label: "snowway.reconnect"))
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            NotificationCenter.default.post(name: .snowWayReconnect, object: nil)
        }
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
        NotificationCenter.default.post(name: .snowWayPassChanged, object: rawValue) // every tab follows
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
    var offline = false // showing the copy saved on the phone because the network failed

    private var saveName: String { "powder-\(pass.rawValue)" }

    // The saved list is on screen before the first frame; load() then only asks the server when it's due.
    init() {
        if let saved = SavedCopy.read(PowderFeed.self, "powder-\(PassChoice.saved.rawValue)") { show(saved) }
    }

    func load(force: Bool = false) async {
        if rows.isEmpty, let saved = SavedCopy.read(PowderFeed.self, saveName) { show(saved) }
        if rows.isEmpty { phase = .loading }
        let asked = pass
        do {
            let feed = try await NativeAPI.powder(pass: asked.apiValue, saveAs: "powder-\(asked.rawValue)", force: force)
            guard asked == pass else { return } // tapped another pass while this one loaded
            show(feed)
            offline = false
        } catch is CancellationError {
        } catch {
            if rows.isEmpty { phase = .failed } else { offline = true }
        }
    }

    private func show(_ feed: PowderFeed) {
        rows = feed.resorts
        SeenRows.remember(rows)
        updatedAt = NativeAPI.parseStamp(feed.updatedAt)
        phase = .loaded
    }

    // The pass changed somewhere else (Alerts, Welcome, the website).
    func follow() async {
        guard PassChoice.saved != pass else { return }
        pass = .saved
        rows = SavedCopy.read(PowderFeed.self, saveName)?.resorts ?? []
        await load()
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
