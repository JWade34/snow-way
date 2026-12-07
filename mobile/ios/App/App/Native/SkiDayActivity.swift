import ActivityKit
import Foundation

// Starts, updates and ends the ski day Live Activity from the recorder. Live Activities end after 8 hours, so a long
// day restarts it at 7.5 hours. Updates at most every 15 seconds (battery), or whenever what you're doing changes.
@MainActor
enum SkiDayActivity {
    private static var activity: Activity<SkiDayAttributes>?
    private static var lastPush = Date.distantPast
    private static var lastNow = ""

    static func update(stats: DayStats?, now: Segmenter.Kind, sport: SkiDay.Sport, started: Date, resort: String?, movedM: Double) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let label: String = switch now {
        case .run: "On a run"
        case .lift: "On a lift"
        case .liftLine: "In line"
        case .transport: "Driving"
        case .idle: "Stopped"
        }
        guard label != lastNow || Date.now.timeIntervalSince(lastPush) >= 15 else { return }
        lastNow = label
        lastPush = .now
        let state = SkiDayAttributes.ContentState(verticalText: Units.verticalNumber(stats?.vertical ?? 0), verticalUnit: Units.verticalUnit,
                                                  runs: stats?.runs ?? 0, topSpeedText: Units.speed(stats?.topSpeed ?? 0), now: label,
                                                  resort: resort, distanceText: Units.distance(movedM))
        if let activity, activity.activityState == .active, Date.now.timeIntervalSince(activity.attributes.started) < 7.5 * 3600 {
            Task { await activity.update(.init(state: state, staleDate: .now.addingTimeInterval(120))) }
        } else {
            if let old = activity { Task { await old.end(nil, dismissalPolicy: .immediate) } }
            activity = try? Activity.request(attributes: SkiDayAttributes(sport: sport.rawValue, started: activity == nil ? started : .now),
                                             content: .init(state: state, staleDate: .now.addingTimeInterval(120)))
        }
    }

    static func end() {
        guard let a = activity else { return }
        activity = nil
        lastNow = ""
        Task { await a.end(nil, dismissalPolicy: .after(.now.addingTimeInterval(15 * 60))) }
    }
}
