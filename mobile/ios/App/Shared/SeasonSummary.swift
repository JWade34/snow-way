import Foundation

// This season's ski days in a few numbers, for the Season widget. The app writes it (already in your units) to the shared
// app group whenever a day is saved or deleted; the widget only reads it. Totals only, never a route.
struct SeasonSummary: Codable {
    var season: String         // "2026/27"
    var days: Int
    var verticalText: String   // "48.2K ft"
    var mountains: Int
    var lastResort: String?
    var lastDate: Date?
    var bars: [Double]         // the last 12 days' vertical, oldest first, for the little chart

    static let key = "snowway.season.summary"
    static let widgetKind = "Season"

    static func load() -> SeasonSummary? {
        guard let data = UserDefaults(suiteName: SnowWayAPI.phoneGroup)?.data(forKey: key) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(SeasonSummary.self, from: data)
    }

    func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        UserDefaults(suiteName: SnowWayAPI.phoneGroup)?.set(try? encoder.encode(self), forKey: Self.key)
    }

    // Seasons run August to July.
    static func seasonStart(_ date: Date, calendar: Calendar = .current) -> Date {
        let c = calendar.dateComponents([.year, .month], from: date)
        let year = (c.month ?? 1) >= 8 ? c.year! : c.year! - 1
        return calendar.date(from: DateComponents(year: year, month: 8, day: 1))!
    }

    static func label(_ start: Date) -> String {
        let y = Calendar.current.component(.year, from: start)
        return "\(y)/\(String(format: "%02d", (y + 1) % 100))"
    }
}
