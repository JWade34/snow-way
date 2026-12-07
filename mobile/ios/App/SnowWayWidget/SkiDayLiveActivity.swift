import ActivityKit
import SwiftUI
import WidgetKit

// The ski day while it records: where you are, big vertical, runs, top speed and distance on the Lock Screen; vertical in
// the Dynamic Island.
struct SkiDayLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SkiDayAttributes.self) { context in
            SkiDayLockScreen(context: context)
                .activityBackgroundTint(Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255).opacity(0.92))
                .activitySystemActionForegroundColor(.white)
                .widgetURL(URL(string: "snowway://ski"))
        } dynamicIsland: { context in
            let s = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(s.now, systemImage: context.attributes.sport == "snowboard" ? "figure.snowboarding" : "figure.skiing.downhill")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white).padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.attributes.started, style: .timer).monospacedDigit().font(.subheadline.weight(.semibold))
                        .foregroundStyle(StormStyle.ice).multilineTextAlignment(.trailing).frame(width: 70).padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        stat(s.verticalText, s.verticalUnit)
                        Spacer()
                        stat("\(s.runs)", s.runs == 1 ? "run" : "runs")
                        Spacer()
                        stat(s.topSpeedText, "top")
                    }
                    .padding(.horizontal, 6)
                }
            } compactLeading: {
                Image(systemName: context.attributes.sport == "snowboard" ? "figure.snowboarding" : "figure.skiing.downhill").foregroundStyle(StormStyle.snow)
            } compactTrailing: {
                Text("\(s.verticalText)′").font(.caption.weight(.bold)).foregroundStyle(StormStyle.snow).monospacedDigit()
            } minimal: {
                Text("\(s.runs)").font(.caption2.weight(.bold)).foregroundStyle(StormStyle.snow)
            }
            .keylineTint(StormStyle.snow)
            .widgetURL(URL(string: "snowway://ski"))
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 0) {
            Text(value).font(.system(size: 22, weight: .heavy, design: .rounded)).foregroundStyle(.white).monospacedDigit()
            Text(label).font(.caption2.weight(.semibold)).foregroundStyle(.white.opacity(0.6))
        }
    }
}

struct SkiDayLockScreen: View {
    let context: ActivityViewContext<SkiDayAttributes>
    var body: some View {
        let s = context.state
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Label(s.now, systemImage: context.attributes.sport == "snowboard" ? "figure.snowboarding" : "figure.skiing.downhill")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(StormStyle.ice).lineLimit(1)
                if let resort = s.resort {
                    Text("· \(resort)").font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
                }
                Spacer(minLength: 6)
                Text(context.attributes.started, style: .timer).monospacedDigit().font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.trailing)
            }
            HStack(alignment: .lastTextBaseline) {
                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    Text(s.verticalText).font(.system(size: 40, weight: .heavy, design: .rounded)).foregroundStyle(StormStyle.snow).monospacedDigit()
                    Text("\(s.verticalUnit) down").font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.7))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(s.runs) \(s.runs == 1 ? "run" : "runs")").font(.headline).foregroundStyle(.white)
                    Text(["Top \(s.topSpeedText)", s.distanceText].compactMap { $0 }.joined(separator: " · "))
                        .font(.subheadline).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
                }
            }
        }
        .padding(16)
    }
}
