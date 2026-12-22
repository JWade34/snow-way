import AppIntents
import SwiftUI
import WidgetKit

// Home Screen and Lock Screen widgets. "Powder Now" shows the snowiest resorts; "My Resort" shows one resort.
// Both read snowway.app's app feed and refresh about every hour. Tapping opens the page in the app.

struct PowderEntry: TimelineEntry {
    let date: Date
    let resorts: [SnowWayAPI.Resort]
    var threeDay = false // tappable toggle: next 3 days instead of next 7
    var passName: String? = nil // "Epic" when the app is set to a pass
}

private func passName() -> String? { SnowWayAPI.savedPass.flatMap { SnowWayAPI.passNames[$0] } }

// Tapping "7 days / 3 days" on a widget flips the window. Runs in the widget, no app launch.
struct ToggleWindowIntent: AppIntent {
    static var title: LocalizedStringResource = "Switch forecast window"
    static let key = "snowway.widget.threeDay"
    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(!UserDefaults.standard.bool(forKey: Self.key), forKey: Self.key)
        return .result()
    }
}

private func threeDay() -> Bool { UserDefaults.standard.bool(forKey: ToggleWindowIntent.key) }

private let sample = [
    SnowWayAPI.Resort(slug: "alta", name: "Alta", region: "Utah, USA", next3DaysIn: 14, next7DaysIn: 22, tempF: 18),
    SnowWayAPI.Resort(slug: "jackson-hole", name: "Jackson Hole", region: "Wyoming, USA", next3DaysIn: 10, next7DaysIn: 18, tempF: 15),
    SnowWayAPI.Resort(slug: "mammoth-mountain", name: "Mammoth", region: "California, USA", next3DaysIn: 8, next7DaysIn: 15, tempF: 24)
]

private func nextRefresh() -> Date { Date().addingTimeInterval(60 * 60) }

struct PowderProvider: TimelineProvider {
    func placeholder(in context: Context) -> PowderEntry { PowderEntry(date: Date(), resorts: sample) }
    func getSnapshot(in context: Context, completion: @escaping (PowderEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PowderEntry>) -> Void) {
        Task {
            var resorts = (try? await SnowWayAPI.powder(limit: 6, pass: SnowWayAPI.savedPass, daily: true)) ?? []
            if threeDay() { resorts.sort { ($0.next3DaysIn ?? 0) > ($1.next3DaysIn ?? 0) } }
            completion(Timeline(entries: [PowderEntry(date: Date(), resorts: resorts, threeDay: threeDay(), passName: passName())], policy: .after(nextRefresh())))
        }
    }
}

struct ResortProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> PowderEntry { PowderEntry(date: Date(), resorts: [sample[0]]) }
    func snapshot(for configuration: PickResortIntent, in context: Context) async -> PowderEntry { placeholder(in: context) }
    func timeline(for configuration: PickResortIntent, in context: Context) async -> Timeline<PowderEntry> {
        var resorts: [SnowWayAPI.Resort] = []
        if let slug = configuration.resort?.id, let r = try? await SnowWayAPI.resort(slug) {
            resorts = [r]
        } else if let top = try? await SnowWayAPI.powder(limit: 1, pass: SnowWayAPI.savedPass) {
            resorts = top
        }
        return Timeline(entries: [PowderEntry(date: Date(), resorts: resorts, threeDay: threeDay())], policy: .after(nextRefresh()))
    }
}

private let ink = Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255)
private let snow = Color(red: 34 / 255, green: 211 / 255, blue: 238 / 255)
private let ice = Color(red: 165 / 255, green: 243 / 255, blue: 252 / 255)
private let label = Color.white.opacity(0.62)

private func link(_ r: SnowWayAPI.Resort?) -> URL { URL(string: r.map { "snowway://resorts/\($0.slug)" } ?? "snowway:///")! }

// The app's sky behind the widget: a heavy gray storm, slate blue snow, or a deep bluebird blue.
private struct WidgetSky: View {
    let sky: String
    var body: some View {
        let top: Color = switch sky {
        case "storm": Color(red: 74 / 255, green: 88 / 255, blue: 110 / 255)
        case "snow": Color(red: 34 / 255, green: 66 / 255, blue: 100 / 255)
        default: Color(red: 22 / 255, green: 96 / 255, blue: 176 / 255)
        }
        LinearGradient(colors: [top, top.opacity(0.6), ink], startPoint: .top, endPoint: .bottom)
            .background(ink)
    }
}

// The week as seven little bars, like the app's rows.
private struct WidgetBars: View {
    let values: [Double]
    var height: CGFloat = 18
    var width: CGFloat = 3.5
    var days = false // weekday letters under each bar
    var body: some View {
        let top = max(values.max() ?? 0, 1)
        HStack(alignment: .bottom, spacing: days ? 0 : 2.5) {
            ForEach(Array(values.prefix(7).enumerated()), id: \.offset) { i, v in
                VStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: min(width / 2, 4), style: .continuous)
                        .fill(v > 0 ? AnyShapeStyle(LinearGradient(colors: [ice, snow], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(Color.white.opacity(0.2)))
                        .frame(width: width, height: v > 0 ? max(3, height * v / top) : 3)
                    if days {
                        Text(Calendar.current.date(byAdding: .day, value: i, to: .now)!.formatted(.dateTime.weekday(.narrow)))
                            .font(.caption2.weight(.semibold)).foregroundStyle(label)
                    }
                }
                .frame(maxWidth: days ? .infinity : nil)
            }
        }
        .frame(height: height, alignment: .bottom)
        .widgetAccentable()
    }
}

struct PowderView: View {
    @Environment(\.widgetFamily) var family
    @Environment(\.widgetRenderingMode) var renderingMode
    @Environment(\.showsWidgetContainerBackground) var showsBackground // false in StandBy and on the Lock Screen
    let entry: PowderEntry
    let title: String

    private func inches(_ r: SnowWayAPI.Resort) -> Int { (entry.threeDay ? r.next3DaysIn : r.next7DaysIn) ?? 0 }
    private var windowLabel: String { entry.threeDay ? "Next 3 days" : "Next 7 days" }
    private var fullColor: Bool { renderingMode == .fullColor }

    // The big number: white to cyan in full color; the system tints it in tinted and clear modes.
    private func bigNumber(_ value: Int, size: CGFloat) -> some View {
        Text("\(value)″")
            .font(.system(size: size, weight: .heavy, design: .rounded))
            .foregroundStyle(fullColor ? AnyShapeStyle(LinearGradient(colors: [.white, ice, snow], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(.primary))
            .shadow(color: fullColor ? snow.opacity(0.35) : .clear, radius: 10, y: 3)
            .widgetAccentable()
            .contentTransition(.numericText())
            .minimumScaleFactor(0.6)
            .lineLimit(1)
    }

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(entry.resorts.first.map { "❄︎ \($0.name) \($0.next7DaysIn ?? 0)″" } ?? "SnowWay")
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Image("snowway.peak").font(.caption2)
                    Text("\(entry.resorts.first?.next7DaysIn ?? 0)″").font(.system(.headline, design: .rounded).weight(.heavy))
                }
            }
            .widgetURL(link(entry.resorts.first))
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Label(title, image: "snowway.peak").font(.caption2.bold()).widgetAccentable()
                ForEach(entry.resorts.prefix(2), id: \.slug) { r in
                    HStack {
                        Text(r.name).font(.caption).lineLimit(1)
                        Spacer(minLength: 4)
                        Text("\(r.next7DaysIn ?? 0)″").font(.system(.caption, design: .rounded).weight(.heavy))
                    }
                }
            }
            .widgetURL(link(entry.resorts.first))
        default:
            content
        }
    }

    // "Next 7 days ⇄" button: tap to flip to the next 3 days.
    private var toggle: some View {
        Button(intent: ToggleWindowIntent()) {
            Label(windowLabel, systemImage: "arrow.left.arrow.right").font(.caption2.weight(.semibold)).foregroundStyle(label)
        }
        .buttonStyle(.plain)
    }

    private var header: some View {
        HStack(spacing: 5) {
            Image("snowway.peak").foregroundStyle(snow).widgetAccentable()
            Text(title).font(.caption2.weight(.bold)).textCase(.uppercase).foregroundStyle(label).lineLimit(1)
            Spacer(minLength: 0)
        }
    }

    private var content: some View {
        let count = family == .systemSmall ? 1 : (family == .systemLarge ? 6 : 3)
        return VStack(alignment: .leading, spacing: family == .systemLarge ? 8 : 6) {
            header
            if entry.resorts.isEmpty {
                Spacer()
                Text("Open SnowWay for the forecast").font(.caption).foregroundStyle(label)
                Spacer()
            } else if count == 1, let r = entry.resorts.first {
                Spacer(minLength: 0)
                bigNumber(inches(r), size: showsBackground ? 46 : 58)
                Text(r.name).font(.headline).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.8)
                if showsBackground { toggle }
            } else {
                // The #1 big, the rest as rows with their week in bars.
                if let first = entry.resorts.first {
                    Link(destination: link(first)) {
                        HStack(alignment: .lastTextBaseline) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(first.name).font(.headline).foregroundStyle(.white).lineLimit(1)
                                Text(first.region).font(.caption2).foregroundStyle(label).lineLimit(1)
                            }
                            Spacer(minLength: 6)
                            bigNumber(inches(first), size: family == .systemLarge ? 44 : 34)
                        }
                    }
                    if family == .systemLarge, let d = first.dailyIn {
                        WidgetBars(values: d, height: 58, width: 18, days: true).padding(.bottom, 6)
                    }
                }
                ForEach(entry.resorts.dropFirst().prefix(count - 1), id: \.slug) { r in
                    Link(destination: link(r)) {
                        HStack(spacing: 8) {
                            Text(r.name).font(.subheadline.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                            Spacer(minLength: 4)
                            if let d = r.dailyIn { WidgetBars(values: d, height: 14) }
                            Text("\(inches(r))″").font(.system(.subheadline, design: .rounded).weight(.heavy)).foregroundStyle(snow)
                                .widgetAccentable().frame(minWidth: 34, alignment: .trailing)
                        }
                    }
                }
                Spacer(minLength: 0)
                toggle
            }
        }
        .widgetURL(link(count == 1 ? entry.resorts.first : nil))
        .containerBackground(for: .widget) { WidgetSky(sky: entry.resorts.first?.skyName ?? "snow") }
    }
}

struct PowderNowWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PowderNow", provider: PowderProvider()) { entry in
            PowderView(entry: entry, title: entry.passName.map { "Powder on \($0)" } ?? "Powder now")
        }
        .configurationDisplayName("Powder Now")
        .description("The ski resorts getting the most snow in the next 7 days.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline, .accessoryCircular])
    }
}

struct MyResortWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "MyResort", intent: PickResortIntent.self, provider: ResortProvider()) { entry in
            PowderView(entry: entry, title: entry.resorts.first?.name ?? "My resort")
        }
        .configurationDisplayName("My Resort")
        .description("The snow forecast for your resort. Press and hold to pick it.")
        .supportedFamilies([.systemSmall, .accessoryRectangular, .accessoryInline, .accessoryCircular])
    }
}

// Your season on the Home Screen and Lock Screen: days, vertical and mountains, with the last 12 days as bars.
// Reads the totals the app writes to the app group (SeasonSummary); never a route.
struct SeasonEntry: TimelineEntry {
    let date: Date
    let summary: SeasonSummary?
}

struct SeasonProvider: TimelineProvider {
    private let sample = SeasonSummary(season: "2026/27", days: 9, verticalText: "112.4K ft", mountains: 3, lastResort: "Vail",
                                       lastDate: .now, bars: [9800, 14100, 12200, 8000, 15600, 11900, 13300, 10400, 12700])
    func placeholder(in context: Context) -> SeasonEntry { SeasonEntry(date: .now, summary: sample) }
    func getSnapshot(in context: Context, completion: @escaping (SeasonEntry) -> Void) {
        completion(SeasonEntry(date: .now, summary: context.isPreview ? sample : SeasonSummary.load()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<SeasonEntry>) -> Void) {
        // The app reloads this when a day is saved; the daily refresh catches a new season starting.
        completion(Timeline(entries: [SeasonEntry(date: .now, summary: SeasonSummary.load())],
                            policy: .after(Calendar.current.startOfDay(for: .now).addingTimeInterval(26 * 3600))))
    }
}

struct SeasonWidgetView: View {
    let entry: SeasonEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let s = entry.summary
        Group {
            switch family {
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(s?.season ?? "This") season").font(.caption2.weight(.semibold)).widgetAccentable()
                    if let s, s.days > 0 {
                        Text("\(s.days) \(s.days == 1 ? "day" : "days") · \(s.verticalText)").font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                        Text(s.lastResort.map { "Last: \($0)" } ?? "\(s.mountains) mountains").font(.caption2).lineLimit(1)
                    } else {
                        Text("No days yet").font(.headline)
                        Text("Start one in SnowWay").font(.caption2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case .accessoryInline:
                Text(s.map { $0.days > 0 ? "\($0.days) days · \($0.verticalText)" : "No ski days yet" } ?? "No ski days yet")
            default:
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(s?.season ?? "This") season").font(.caption.weight(.heavy)).foregroundStyle(snow).textCase(.uppercase)
                    if let s, s.days > 0 {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text("\(s.days)").font(.system(size: 40, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                            Text(s.days == 1 ? "day" : "days").font(.subheadline.weight(.semibold)).foregroundStyle(label)
                        }
                        Text(s.verticalText).font(.headline).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
                        Spacer(minLength: 0)
                        if s.bars.count > 1 {
                            WidgetBars(values: s.bars, height: family == .systemMedium ? 30 : 22, width: family == .systemMedium ? 10 : 6)
                        }
                        Text(s.lastResort.map { "Last: \($0)" } ?? "\(s.mountains) \(s.mountains == 1 ? "mountain" : "mountains")")
                            .font(.caption2.weight(.semibold)).foregroundStyle(label).lineLimit(1)
                    } else {
                        Spacer(minLength: 0)
                        Text("Your first day goes here").font(.headline).foregroundStyle(.white)
                        Text("Tap to start one.").font(.caption).foregroundStyle(label)
                        Spacer(minLength: 0)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .widgetURL(URL(string: (s?.days ?? 0) > 0 ? "snowway://ski" : "snowway://ski/start"))
        .containerBackground(for: .widget) { WidgetSky(sky: "clear") }
    }
}

struct SeasonWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: SeasonSummary.widgetKind, provider: SeasonProvider()) { entry in
            SeasonWidgetView(entry: entry)
        }
        .configurationDisplayName("My Season")
        .description("Your ski days and vertical this season.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

// Control Center and Action button: "Where's the powder" opens the snowiest resorts (iOS 18).
@available(iOS 18.0, *)
struct PowderControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "app.snowway.powder-control") {
            ControlWidgetButton(action: OpenPowderIntent()) {
                // Control Center draws only built-in symbols here: the custom peak showed as a blank circle (12/22).
                Label("Where's the powder", systemImage: "snowflake")
            }
        }
        .displayName("Where's the powder")
        .description("Opens SnowWay's powder rankings.")
    }
}

@main
struct SnowWayWidgets: WidgetBundle {
    var body: some Widget {
        PowderNowWidget()
        MyResortWidget()
        StormLiveActivity()
        SkiDayLiveActivity()
        SeasonWidget()
        if #available(iOS 18.0, *) { PowderControl(); StartSkiDayControl() }
    }
}

// Control Center, Lock Screen and the Action button: one press starts recording a ski day (iOS 18).
@available(iOS 18.0, *)
struct StartSkiDayControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "app.snowway.start-day-control") {
            ControlWidgetButton(action: StartSkiDayIntent()) {
                Label("Start ski day", systemImage: "figure.skiing.downhill")
            }
        }
        .displayName("Start ski day")
        .description("Starts recording your runs and vertical in SnowWay.")
    }
}
