import ActivityKit
import SwiftUI
import WidgetKit

// The storm tracker on the Lock Screen and in the Dynamic Island, like a flight tracker for snow: a live countdown
// to when the snow starts, then what's fallen once it does. Tapping opens the resort in the app.
struct StormLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StormAttributes.self) { context in
            StormLockScreen(state: context.state)
                .activityBackgroundTint(Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255).opacity(0.92))
                .activitySystemActionForegroundColor(.white)
                .widgetURL(URL(string: "snowway://resorts/\(context.attributes.slug)"))
        } dynamicIsland: { context in
            let s = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(s.resortName, image: "snowway.peak").font(.headline).foregroundStyle(.white).lineLimit(1)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(s.next3DaysIn)″").font(.system(size: 30, weight: .heavy, design: .rounded)).foregroundStyle(StormStyle.snow)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    StormStatus(state: s).font(.subheadline.weight(.semibold)).padding(.horizontal, 4)
                }
            } compactLeading: {
                Image("snowway.peak").foregroundStyle(StormStyle.snow)
            } compactTrailing: {
                if let start = s.upcomingStart {
                    Text(timerInterval: Date.now...start, countsDown: true, showsHours: true)
                        .monospacedDigit().font(.caption.weight(.semibold)).multilineTextAlignment(.trailing)
                        .minimumScaleFactor(0.8).lineLimit(1).frame(width: 66, alignment: .trailing).foregroundStyle(StormStyle.snow)
                } else {
                    Text("\(s.next3DaysIn)″").foregroundStyle(StormStyle.snow)
                }
            } minimal: {
                Text("\(s.next3DaysIn)″").font(.caption2.weight(.bold)).foregroundStyle(StormStyle.snow)
            }
            .keylineTint(StormStyle.snow)
            .widgetURL(URL(string: "snowway://resorts/\(context.attributes.slug)"))
        }
    }
}

enum StormStyle {
    static let snow = Color(red: 103 / 255, green: 232 / 255, blue: 249 / 255)
    static let ice = Color(red: 165 / 255, green: 243 / 255, blue: 252 / 255)
}

extension StormAttributes.ContentState {
    // The start time, only while it's still ahead (otherwise the timer would sit at 0:00).
    var upcomingStart: Date? {
        guard snowing != true, let startsAt, startsAt > .now else { return nil }
        return startsAt
    }
}

// "Snow starts in 9:12:04", "Snowing now · 6″ so far", or the week's total for trackers without a start time.
struct StormStatus: View {
    let state: StormAttributes.ContentState
    var body: some View {
        if let start = state.upcomingStart {
            HStack(spacing: 6) {
                Text("Snow starts in").foregroundStyle(.white.opacity(0.7))
                Text(timerInterval: Date.now...start, countsDown: true).monospacedDigit().foregroundStyle(.white)
            }
        } else if state.snowing == true {
            HStack(spacing: 6) {
                Image(systemName: "cloud.snow.fill").foregroundStyle(StormStyle.snow)
                Text("Snowing now").foregroundStyle(.white)
                if let fallen = state.fallenIn, fallen > 0 { Text("· \(fallen)″ in 48 hrs").foregroundStyle(.white.opacity(0.7)) }
            }
        } else {
            Text("\(state.headline) · \(state.next7DaysIn)″ this week").foregroundStyle(.white.opacity(0.7))
        }
    }
}

struct StormLockScreen: View {
    let state: StormAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Label(state.headline, image: "snowway.peak").font(.caption.weight(.bold)).textCase(.uppercase).foregroundStyle(.white.opacity(0.6))
                    Text(state.resortName).font(.title3.weight(.bold)).foregroundStyle(.white).lineLimit(1)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text("\(state.next3DaysIn)″")
                        .font(.system(size: 40, weight: .heavy, design: .rounded))
                        .foregroundStyle(LinearGradient(colors: [.white, StormStyle.ice, StormStyle.snow], startPoint: .top, endPoint: .bottom))
                        .contentTransition(.numericText())
                    Text("next 3 days").font(.caption2.weight(.semibold)).foregroundStyle(.white.opacity(0.6))
                }
            }
            StormStatus(state: state).font(.subheadline.weight(.semibold))
            // A bar that fills as the storm gets closer (over its last 24 hours), like a flight's progress.
            if let start = state.upcomingStart {
                ProgressView(timerInterval: start.addingTimeInterval(-24 * 3600)...start, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
                    .tint(StormStyle.snow)
            }
        }
        .padding(16)
    }
}
