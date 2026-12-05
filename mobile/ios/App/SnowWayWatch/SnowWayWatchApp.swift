import SwiftUI
import WidgetKit

// Apple Watch app: the snowiest resorts this week, optionally only on your pass. Reads snowway.app's app feed.
@main
struct SnowWayWatchApp: App {
    init() {
        // Builds before the App Group kept the pass in the app's own defaults: carry it over once.
        let group = UserDefaults(suiteName: SnowWayAPI.watchGroup)
        if group?.string(forKey: SnowWayAPI.passKey) == nil, let old = UserDefaults.standard.string(forKey: SnowWayAPI.passKey) {
            group?.set(old, forKey: SnowWayAPI.passKey)
        }
    }

    var body: some Scene {
        WindowGroup { PowderList() }
    }
}

let snowCyan = Color(red: 34 / 255, green: 211 / 255, blue: 238 / 255)
let iceCyan = Color(red: 165 / 255, green: 243 / 255, blue: 252 / 255)
let snowGradient = LinearGradient(colors: [.white, iceCyan, snowCyan], startPoint: .top, endPoint: .bottom)

// The same sky as the iPhone app behind a resort: storm gray, snowy slate, or bluebird blue.
func watchSky(_ resort: SnowWayAPI.Resort) -> LinearGradient {
    let top: Color = switch resort.skyName {
    case "storm": Color(red: 74 / 255, green: 88 / 255, blue: 110 / 255)
    case "snow": Color(red: 34 / 255, green: 66 / 255, blue: 100 / 255)
    default: Color(red: 22 / 255, green: 96 / 255, blue: 176 / 255)
    }
    return LinearGradient(colors: [top, top.opacity(0.35), .black], startPoint: .top, endPoint: .bottom)
}

// The week as seven little bars.
struct WatchBars: View {
    let values: [Double]
    var height: CGFloat = 16
    var width: CGFloat = 3.5
    var body: some View {
        let top = max(values.max() ?? 0, 1)
        HStack(alignment: .bottom, spacing: width * 0.7) {
            ForEach(Array(values.prefix(7).enumerated()), id: \.offset) { _, v in
                Capsule().fill(v > 0 ? AnyShapeStyle(LinearGradient(colors: [iceCyan, snowCyan], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(Color.white.opacity(0.2)))
                    .frame(width: width, height: v > 0 ? max(width, height * v / top) : width)
            }
        }
        .frame(height: height, alignment: .bottom)
        .accessibilityHidden(true)
    }
}

struct PowderList: View {
    @AppStorage(SnowWayAPI.passKey, store: UserDefaults(suiteName: SnowWayAPI.watchGroup)) private var pass = ""
    @AppStorage("snowway.watch.lastList") private var cached = Data() // last good list, shown while offline
    @State private var resorts: [SnowWayAPI.Resort] = []
    @State private var failure: String?
    @State private var loading = true

    var body: some View {
        NavigationStack {
            List {
                Picker("Pass", selection: $pass) {
                    Text("All resorts").tag("")
                    ForEach(SnowWayAPI.passNames.sorted(by: { $0.value < $1.value }), id: \.key) { key, name in
                        Text(name).tag(key)
                    }
                }
                if loading && resorts.isEmpty {
                    ProgressView().frame(maxWidth: .infinity)
                } else if let failure, resorts.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Can't reach SnowWay right now.").font(.footnote)
                        Text(failure).font(.caption2).foregroundStyle(.secondary)
                        Button("Try again") { Task { await load() } }
                    }
                } else {
                    ForEach(Array(resorts.enumerated()), id: \.element.slug) { index, resort in
                        NavigationLink(value: resort) { ResortRow(rank: index + 1, resort: resort) }
                    }
                }
            }
            .navigationTitle("Powder")
            .navigationDestination(for: SnowWayAPI.Resort.self) { ResortDetail(resort: $0) }
            .refreshable { await load() }
            .task(id: pass) {
                if resorts.isEmpty, let saved = try? JSONDecoder().decode([SnowWayAPI.Resort].self, from: cached) { resorts = saved }
                await load()
            }
        }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        do {
            resorts = try await SnowWayAPI.powder(limit: 10, pass: pass.isEmpty ? nil : pass, daily: true)
            failure = nil
            cached = (try? JSONEncoder().encode(resorts)) ?? Data()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            failure = error.localizedDescription
        }
    }
}

struct ResortRow: View {
    let rank: Int
    let resort: SnowWayAPI.Resort

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(rank). \(resort.name)").font(.headline).lineLimit(2)
                if let d = resort.dailyIn { WatchBars(values: d, height: 12, width: 3) }
                else { Text(resort.region).font(.caption2).foregroundStyle(.secondary).lineLimit(1) }
            }
            Spacer(minLength: 4)
            Text("\(resort.next7DaysIn ?? 0)″").font(.system(.title3, design: .rounded).weight(.heavy)).foregroundStyle(snowCyan)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(rank). \(resort.spokenForecast)")
    }
}

struct ResortDetail: View {
    let resort: SnowWayAPI.Resort

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(resort.region).font(.caption2).foregroundStyle(.secondary)
                Text("\(resort.next7DaysIn ?? 0)″").font(.system(size: 52, weight: .heavy, design: .rounded)).foregroundStyle(snowGradient)
                    .shadow(color: snowCyan.opacity(0.4), radius: 8, y: 2)
                Text("next 7 days").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                if let d = resort.dailyIn { WatchBars(values: d, height: 34, width: 9).padding(.vertical, 4) }
                Divider()
                stat("Next 3 days", "\(resort.next3DaysIn ?? 0)″")
                if let t = resort.tempF { stat("Now", "\(t)°F") }
                if let m = resort.miles { stat("Distance", "\(m) mi") }
                Text("Forecast at mid-mountain. Check the resort's report before you drive.")
                    .font(.footnote).foregroundStyle(.secondary).padding(.top, 4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(resort.name)
        .containerBackground(watchSky(resort), for: .navigation)
    }

    private func stat(_ label: String, _ value: String) -> some View {
        HStack { Text(label).foregroundStyle(.secondary); Spacer(); Text(value).bold() }.font(.body)
    }
}
