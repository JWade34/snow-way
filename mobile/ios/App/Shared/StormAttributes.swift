import ActivityKit
import Foundation

// The storm tracker Live Activity. snowway.app starts and updates it by push (see app/services/storm_tracker.rb),
// so these names must match the JSON the server sends.
struct StormAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var resortName: String
        var next3DaysIn: Int
        var next7DaysIn: Int
        var headline: String
        var updatedAt: Date
        // Added in 2.0 (optional, so trackers started by an older server still decode):
        var startsAt: Date?   // when the snow starts; the Lock Screen counts down to it
        var snowing: Bool?    // it's snowing now
        var fallenIn: Int?    // snow in the last 48 hours
    }

    var slug: String
    var resortName: String
}
