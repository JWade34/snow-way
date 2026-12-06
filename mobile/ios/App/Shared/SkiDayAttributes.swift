import ActivityKit
import Foundation

// A ski day on the Lock Screen and in the Dynamic Island while recording: vertical, runs, top speed, and what you're
// doing right now. Updated by the app itself (no server), so it works with no signal on the mountain.
struct SkiDayAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var verticalText: String  // "4,820" (in the person's units)
        var verticalUnit: String  // "ft"
        var runs: Int
        var topSpeedText: String  // "41 mph"
        var now: String           // "On a run", "On a lift", "In line", "Stopped"
    }
    var sport: String   // "ski" or "snowboard"
    var started: Date
}
