import StoreKit
import CoreLocation
import MapKit
import SwiftUI

// The Track tab: start a day, watch it live, then your days. Free keeps this week's days in full; Plus keeps the
// whole season (older days show their date with a Plus badge, never deleted, so upgrading later shows everything).
struct TrackView: View {
    @State private var askReview = false
    @State private var recorder = TrackRecorder.shared
    @State private var plus = PlusStore.shared
    @State private var sport: SkiDay.Sport = SkiDay.Sport(rawValue: UserDefaults.standard.string(forKey: "snowway.track.sport") ?? "") ?? .ski
    @State private var days: [SkiDay] = SkiDayStore.all()
    @State private var scrolled = false
    @State private var asking = false
    @State private var confirmEnd = false
    @State private var showing: SkiDay?
    @State private var showPlus = false
    @State private var trips: [TripSummary] = []

    // Free keeps your last 7 ski days, open for good: a once-a-year trip never locks. Plus keeps every season.
    @Environment(\.horizontalSizeClass) private var sizeClass
    private var wide: Bool { sizeClass == .regular && !days.isEmpty } // iPad with days: two columns
    private static let freeDays = 7
    private func locked(_ day: SkiDay) -> Bool {
        guard !plus.isActive else { return false }
        return days.filter { $0.start > day.start }.count >= Self.freeDays
    }

    var body: some View {
        NavigationStack {
            ScrollView { VStack(spacing: 0) {
                TabTitle(title: "Track", scrolled: $scrolled) { EmptyView() }
                    .padding(.horizontal, wide ? 8 : 0)
                    .readableColumn(wide ? 1180 : 760)
                if wide {
                    // iPad: today and your totals on the left, the seasons on the right, instead of one long phone column.
                    HStack(alignment: .top, spacing: 24) {
                        VStack(alignment: .leading, spacing: 22) {
                            todayCard
                            lifetime
                            upcoming
                        }
                        .frame(maxWidth: 520)
                        VStack(alignment: .leading, spacing: 22) { seasonsList }
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 40)
                    .readableColumn(1180)
                    .task { await loadTrips() }
                } else {
                    VStack(alignment: .leading, spacing: 22) {
                        todayCard
                        daysList
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 40)
                    .readableColumn()
                }
            } }
            .defaultScrollAnchor(debugAnchor)
            .background { SkyBackground(mood: recorder.state == .idle ? .bluebird : .snowing, height: 420).ignoresSafeArea() }
            .tabTitleBar("Track", scrolled: scrolled)
            .sheet(isPresented: $asking) {
                TrackPermissionView {
                    asking = false
                    recorder.start(sport)
                }
            }
            .sheet(item: $showing, onDismiss: { if askReview { askReview = false; AppReview.ask() } }) { day in DayDetailView(day: day) { days = SkiDayStore.all() } }
            .sheet(isPresented: $showPlus) { PlusSheet(from: "season") }
            .confirmationDialog("End your ski day?", isPresented: $confirmEnd, titleVisibility: .visible) {
                Button("End and save") { Task { await end() } }
                Button("Keep recording", role: .cancel) {}
            } message: { Text("It saves to your days and to Apple Health.") }
            .onChange(of: recorder.lastDay) { _, day in
                guard let day else { return }
                days = SkiDayStore.all()
                askReview = day.runs.count >= 3 // a real day on the hill: the best moment to ask for a rating
                showing = day
                recorder.clearLastDay()
            }
            .task { await CrewDays.retryUnshared(); days = SkiDayStore.all() } // days that ended with no signal
            .onReceive(NotificationCenter.default.publisher(for: .snowWayDaysChanged)) { _ in days = SkiDayStore.all() } // a friend's tag added one
            .onReceive(NotificationCenter.default.publisher(for: .snowWayStartDay)) { _ in startFromShortcut() }
            .onAppear {
                days = SkiDayStore.all()
                Analytics.screen("ski")
                startFromShortcut() // a cold launch from Control Center: the tab appears after the request
                #if DEBUG
                if ProcessInfo.processInfo.environment["SNOWWAY_REPLAY"] != nil { recorder.replayDemo() }
                Task {
                    if ProcessInfo.processInfo.environment["SNOWWAY_DEMO_SEASON"] != nil { await DemoSeason.fill(); days = SkiDayStore.all() } // screenshots
                    if ProcessInfo.processInfo.environment["SNOWWAY_DAY"] == "latest" { showing = SkiDayStore.all().first } // tests: open the newest day
                }
                #endif
            }
        }
        .tint(.white)
    }

    // MARK: Start

    private var startCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Record your day").font(.title2.weight(.bold)).foregroundStyle(.white)
            Text("Runs, vertical and top speed, counted for you. Phone in your pocket, screen off. Saved to Apple Health.")
                .font(.subheadline).foregroundStyle(Brand.label).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                ForEach(SkiDay.Sport.allCases, id: \.self) { s in
                    let on = sport == s
                    Button {
                        withAnimation(.snappy) { sport = s }
                        UserDefaults.standard.set(s.rawValue, forKey: "snowway.track.sport")
                    } label: {
                        Label(s.label, systemImage: s.symbol).font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .foregroundStyle(on ? Brand.ink : .white)
                            .background(on ? Color.white : Color.white.opacity(0.08), in: Capsule())
                            .overlay(Capsule().strokeBorder(on ? .clear : .white.opacity(0.14)))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .sensoryFeedback(.selection, trigger: sport)
            Button { start() } label: {
                Label("Start \(sport == .ski ? "ski" : "snowboard") day", systemImage: "record.circle")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .padding(18)
        .glassCard(24)
    }

    // Screenshots: SNOWWAY_SCROLL=0.4 opens the tab scrolled that far down (the season logbook).
    private var debugAnchor: UnitPoint? {
        #if DEBUG
        if let y = ProcessInfo.processInfo.environment["SNOWWAY_SCROLL"].flatMap(Double.init) { return UnitPoint(x: 0.5, y: y) }
        #endif
        return nil
    }

    private func start() {
        if recorder.locationUndecided || UserDefaults.standard.object(forKey: "snowway.track.asked") == nil { asking = true }
        else { recorder.start(sport) }
    }

    private func startFromShortcut() {
        guard TrackStart.pending else { return }
        TrackStart.pending = false
        Analytics.capture("ski_day_shortcut", ["recording": recorder.state != .idle])
        if recorder.state == .idle { start() } // already recording: just show it
    }

    // MARK: Live

    private var liveCard: some View {
        let s = recorder.stats
        return VStack(alignment: .leading, spacing: 18) {
            HStack {
                HStack(spacing: 8) {
                    Circle().fill(Brand.snow).frame(width: 9, height: 9)
                        .phaseAnimator([1.0, 0.3]) { v, p in v.opacity(p) } animation: { _ in .easeInOut(duration: 0.9) }
                    Text(nowLabel).font(.subheadline.weight(.semibold)).foregroundStyle(Brand.ice)
                    if let r = recorder.resort {
                        Text("· \(r.name)").font(.subheadline.weight(.semibold)).foregroundStyle(Brand.label).lineLimit(1)
                    }
                }
                Spacer()
                if let start = recorder.startedAt {
                    Text(start, style: .timer).monospacedDigit().font(.subheadline.weight(.semibold)).foregroundStyle(Brand.label)
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text(Units.verticalNumber(s?.vertical ?? 0)).font(.snowNumber(76)).foregroundStyle(
                        LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                        .contentTransition(.numericText())
                    Text(Units.verticalUnit).font(.title3.weight(.bold)).foregroundStyle(Brand.label)
                }
                Text("vertical today").font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                Text(movedLine).font(.footnote.weight(.semibold)).monospacedDigit().foregroundStyle(Brand.label)
                    .contentTransition(.numericText()).padding(.top, 4)
            }
            .accessibilityElement(children: .combine)
            SkiDayMap(paths: recorder.paths, resort: recorder.resortMap, live: true)
                .frame(height: 230)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            HStack(spacing: 0) {
                liveStat("\(s?.runs ?? 0)", (s?.runs ?? 0) == 1 ? "Run" : "Runs")
                liveStat(Units.speedNumber(s?.topSpeed ?? 0), "Top \(Units.speedUnit)")
                liveStat("\(s?.lifts ?? 0)", (s?.lifts ?? 0) == 1 ? "Lift" : "Lifts")
                liveStat(Units.duration(s?.timeInLines ?? 0), "In line")
            }
            .padding(.vertical, 12)
            .glassCard(18)
            Button { confirmEnd = true } label: {
                Group {
                    if recorder.state == .finishing { ProgressView().tint(.white) } else { Label("End day", systemImage: "stop.fill") }
                }
                .font(.headline)
                .frame(maxWidth: .infinity).padding(.vertical, 8)
            }
            .glassButton()
            .disabled(recorder.state == .finishing)
        }
        .padding(18)
        .glassCard(24)
        .animation(.snappy, value: s?.runs)
    }

    // Counts up from the first steps, even before the first run.
    private var movedLine: String {
        var parts = ["\(Units.distance(recorder.movedM)) moved"]
        if let e = recorder.elevationM { parts.append("\(Units.vertical(e)) elevation") }
        return parts.joined(separator: " · ")
    }

    private var nowLabel: String {
        switch recorder.now {
        case .run: "On a run"
        case .lift: "On a lift"
        case .liftLine: "In line"
        case .transport: "Driving"
        case .idle: recorder.stats == nil ? "Recording" : "Stopped"
        }
    }

    private func liveStat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.snowNumber(24, weight: .bold)).foregroundStyle(.white).contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.caption.weight(.semibold)).foregroundStyle(Brand.label).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }

    private func end() async {
        // The nearest resort names the day (within about 20 miles).
        var name: String?, slug: String?
        if let spot = CLLocationManager().location?.coordinate,
           let near = try? await NativeAPI.powder(pass: nil, near: (spot.latitude, spot.longitude), nearest: true, limit: 1).resorts.first,
           (near.miles ?? 99) <= 20 {
            name = near.name
            slug = near.slug
        }
        await recorder.stop(resortName: name, resortSlug: slug)
    }

    // MARK: Days

    // MARK: Logbook

    // Your skiing, like a trophy case: lifetime totals, where you've skied, your next trip, then each season.
    // Start (or the live day), and the settings link if location is off.
    @ViewBuilder private var todayCard: some View {
        VStack(alignment: .leading, spacing: 22) {
            if recorder.state == .idle { startCard } else { liveCard }
            if let problem = recorder.permissionProblem {
                Button(problem) {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                .font(.footnote.weight(.semibold)).foregroundStyle(Brand.amber)
            }
        }
    }

    @ViewBuilder private var seasonsList: some View {
        ForEach(seasons, id: \.start) { season in seasonSection(season) }
        if !plus.isActive && days.count > Self.freeDays {
            Text("Free keeps your last \(Self.freeDays) ski days. Plus keeps every season.").font(.footnote).foregroundStyle(Brand.muted)
        }
    }

    @ViewBuilder private var daysList: some View {
        VStack(alignment: .leading, spacing: 22) {
            if !days.isEmpty { lifetime }
            upcoming
            if days.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    SectionLabel("Your days")
                    Text("Your ski days show here: runs, vertical and top speed for each one, season by season.")
                        .font(.subheadline).foregroundStyle(Brand.label)
                }
            } else {
                seasonsList
            }
        }
        .task { await loadTrips() }
    }

    private var lifetime: some View {
        let vertical = days.reduce(0) { $0 + $1.verticalM }
        let places = Set(days.compactMap(\.resort)).count
        let lifts = days.filter { $0.taggedBy == nil }.reduce(0) { $0 + $1.lifts } // a friend's tag has no lifts of yours
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 0) {
                logStat("\(days.count)", days.count == 1 ? "day" : "days")
                Divider().frame(height: 34).overlay(.white.opacity(0.15))
                logStat(Units.shortVertical(vertical), "vertical")
                Divider().frame(height: 34).overlay(.white.opacity(0.15))
                logStat("\(places)", places == 1 ? "mountain" : "mountains")
                Divider().frame(height: 34).overlay(.white.opacity(0.15))
                logStat("\(lifts)", lifts == 1 ? "lift ride" : "lift rides")
            }
            if !pins.isEmpty {
                Map(initialPosition: pinsRegion, interactionModes: []) {
                    ForEach(pins, id: \.name) { pin in
                        Annotation(pin.name, coordinate: pin.coordinate) {
                            Image(systemName: "mappin.circle.fill").font(.title3).foregroundStyle(Brand.snow)
                                .background(Circle().fill(Brand.ink).padding(2))
                        }
                    }
                }
                .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
                .frame(height: 170)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .allowsHitTesting(false)
                .accessibilityLabel("Map of where you've skied: \(pins.map(\.name).formatted(.list(type: .and)))")
            }
        }
        .padding(16)
        .glassCard(22)
    }

    private func logStat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.snowNumber(24, weight: .bold)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.caption.weight(.semibold)).foregroundStyle(Brand.label)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    // The region around your mountains, never closer than a few states across (one pin would zoom to the parking lot).
    private var pinsRegion: MapCameraPosition {
        let lats = pins.map(\.coordinate.latitude), lngs = pins.map(\.coordinate.longitude)
        guard let minLat = lats.min(), let maxLat = lats.max(), let minLng = lngs.min(), let maxLng = lngs.max() else { return .automatic }
        let center = CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLng + maxLng) / 2)
        return .region(MKCoordinateRegion(center: center, span: MKCoordinateSpan(latitudeDelta: max(8, (maxLat - minLat) * 1.6),
                                                                                  longitudeDelta: max(12, (maxLng - minLng) * 1.6))))
    }

    // One pin per mountain, where the day started.
    private var pins: [(name: String, coordinate: CLLocationCoordinate2D)] {
        var seen = Set<String>(), out: [(name: String, coordinate: CLLocationCoordinate2D)] = []
        for day in days {
            guard let name = day.resort, !seen.contains(name), let p = day.route.first, p.count == 2 else { continue }
            seen.insert(name)
            out.append((name, CLLocationCoordinate2D(latitude: p[0], longitude: p[1])))
        }
        return out
    }

    // Your crews' trips coming up (from the Plan tab), or a nudge to plan one.
    @ViewBuilder private var upcoming: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Upcoming")
            if trips.isEmpty {
                Button { AppShell.route("/plan") } label: {
                    Label("Plan your next trip", systemImage: "plus.circle.fill").font(.headline).foregroundStyle(Brand.snow)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                }
                .buttonStyle(.plain)
                .glassCard(20)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(trips.prefix(3).enumerated()), id: \.element.id) { i, trip in
                        Button { AppShell.openTrip(trip.token) } label: {
                            HStack(spacing: 14) {
                                Image(systemName: "airplane").font(.title3).foregroundStyle(Brand.snow)
                                    .frame(width: 44, height: 44).background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(trip.resort).font(.body.weight(.semibold)).foregroundStyle(.white)
                                    Text("\(trip.dates) · \(trip.crew)").font(.footnote).foregroundStyle(Brand.label).lineLimit(1)
                                }
                                Spacer()
                                Text(trip.countdown).font(.subheadline.weight(.bold)).foregroundStyle(Brand.ice)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 12).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if i < min(trips.count, 3) - 1 { Divider().overlay(.white.opacity(0.1)).padding(.leading, 72) }
                    }
                }
                .glassCard(20)
            }
        }
    }

    private func loadTrips() async {
        let tokens = await CrewsStore.tokens()
        guard !tokens.isEmpty else { trips = []; return }
        struct List: Decodable { let trips: [TripSummary] }
        trips = (try? await NativeAPI.get("/api/app/trips", [URLQueryItem(name: "tokens", value: tokens.joined(separator: ","))], as: List.self))?.trips ?? []
    }

    // Seasons run August to July ("2026/27"), newest first.
    private struct Season { let start: Date; let days: [SkiDay]
        var label: String {
            let y = Calendar.current.component(.year, from: start)
            return "\(y)/\(String(format: "%02d", (y + 1) % 100)) season"
        }
    }
    private var seasons: [Season] {
        let cal = Calendar.current
        let grouped = Dictionary(grouping: days) { day -> Date in
            let c = cal.dateComponents([.year, .month], from: day.start)
            let year = (c.month ?? 1) >= 8 ? c.year! : c.year! - 1
            return cal.date(from: DateComponents(year: year, month: 8, day: 1))!
        }
        return grouped.map { Season(start: $0.key, days: $0.value.sorted { $0.start > $1.start }) }.sorted { $0.start > $1.start }
    }

    private func seasonSection(_ season: Season) -> some View {
        let vertical = season.days.reduce(0) { $0 + $1.verticalM }
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(season.label.capitalized(with: nil)).font(.title3.weight(.bold)).foregroundStyle(.white)
                Spacer()
                Text("\(season.days.count) \(season.days.count == 1 ? "day" : "days") · \(Units.shortVertical(vertical))")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Brand.label)
            }
            if season.days.count > 1 { SeasonBars(days: season.days.reversed()) }
            VStack(spacing: 0) {
                ForEach(Array(season.days.enumerated()), id: \.element.id) { i, day in
                    let locked = locked(day)
                    Button {
                        if locked { PlusStore.gate("season_day"); showPlus = true } else { showing = day }
                    } label: { DayRow(day: day, locked: locked) }
                    .buttonStyle(.plain)
                    if i < season.days.count - 1 { Divider().overlay(.white.opacity(0.1)).padding(.leading, 60) }
                }
            }
            .glassCard(20)
        }
    }
}

// Set when Control Center, the Action button or Siri asks to start a day; the Track tab picks it up when it appears.
enum TrackStart { @MainActor static var pending = false }

extension Notification.Name {
    static let snowWayStartDay = Notification.Name("snowWayStartDay")
}

// The season at a glance: one bar per day in order, as tall as its vertical, colored by mountain.
struct SeasonBars: View {
    let days: [SkiDay] // oldest first

    static let palette: [Color] = [Brand.snow, Color(red: 1.0, green: 0.72, blue: 0.3), Color(red: 0.55, green: 0.85, blue: 0.45),
                                   Color(red: 0.95, green: 0.5, blue: 0.7), Color(red: 0.7, green: 0.6, blue: 1.0), Brand.ice]

    // Mountains by how many days you spent there, so your home mountain keeps the first color.
    private var mountains: [String] {
        let counts = Dictionary(grouping: days) { $0.resort ?? "Other" }.mapValues(\.count)
        return counts.keys.sorted { (counts[$0]!, $1) > (counts[$1]!, $0) }
    }
    private func color(_ day: SkiDay) -> Color {
        let i = mountains.firstIndex(of: day.resort ?? "Other") ?? 0
        return i < Self.palette.count - 1 ? Self.palette[i] : Self.palette.last!.opacity(0.6)
    }

    var body: some View {
        let tallest = max(1, days.map(\.verticalM).max() ?? 1)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .bottom, spacing: days.count > 40 ? 2 : 4) {
                ForEach(days, id: \.id) { day in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(color(day))
                        .frame(maxWidth: 22)
                        .frame(height: max(4, 64 * day.verticalM / tallest))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .bottomLeading)
            FlowLayout(spacing: 12, lineSpacing: 6) {
                ForEach(mountains.prefix(Self.palette.count - 1), id: \.self) { name in
                    HStack(spacing: 5) {
                        Circle().fill(Self.palette[mountains.firstIndex(of: name)!]).frame(width: 8, height: 8)
                        Text(name).font(.caption.weight(.semibold)).foregroundStyle(Brand.label)
                    }
                }
                if mountains.count >= Self.palette.count {
                    Text("+\(mountains.count - Self.palette.count + 1) more").font(.caption.weight(.semibold)).foregroundStyle(Brand.muted)
                }
            }
        }
        .padding(14)
        .glassCard(20)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(days.count) days this season: " + mountains.map { name in
            let n = days.filter { ($0.resort ?? "Other") == name }.count
            return "\(n) at \(name)"
        }.joined(separator: ", "))
    }
}

struct DayRow: View {
    let day: SkiDay
    var locked = false
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: day.sport.symbol).font(.title3).foregroundStyle(Brand.snow)
                .frame(width: 44, height: 44).background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text(day.resort ?? day.start.formatted(.dateTime.weekday(.wide))).font(.body.weight(.semibold)).foregroundStyle(.white)
                Text(day.start.formatted(.dateTime.month(.abbreviated).day().year())).font(.footnote).foregroundStyle(Brand.label)
            }
            Spacer()
            if locked {
                Text("PLUS").font(.system(size: 10, weight: .heavy)).foregroundStyle(Brand.ink)
                    .padding(.horizontal, 6).padding(.vertical, 3).background(Brand.snow, in: Capsule())
            } else {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Units.vertical(day.verticalM)).font(.subheadline.weight(.bold)).foregroundStyle(.white)
                    Text("\(day.runCount) \(day.runCount == 1 ? "run" : "runs")").font(.footnote).foregroundStyle(Brand.label)
                }
            }
        }
        .padding(14)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

// The day, after it ends (and from Your days): the big numbers, every run, and that it's in Apple Health.
struct DayDetailView: View {
    let day: SkiDay
    var changed: () -> Void = {}
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false
    @State private var resortMap: ResortTrailMap?
    @State private var rodeWith: [String]?
    @State private var tagging = false
    @AppStorage("snowway.emailSaved") private var emailSaved = false
    @State private var tags: [SkiDay.Tag] = []
    @State private var shareImage: UIImage?
    private var milestone: Milestone? { day.taggedBy == nil ? Milestone.for(day, in: SkiDayStore.all()) : nil }

    private var tallestName: String? {
        day.runs.max { $0.verticalM < $1.verticalM }?.name
    }

    // Rode with: crew members tagged automatically, plus friends you tagged by text (invited until they open it).
    private var rodeWithCard: some View {
        let crewNames = rodeWith ?? []
        let joinedNames = Set(crewNames.map { $0.lowercased() })
        let invited = tags.filter { $0.joined != true && !joinedNames.contains($0.name.lowercased()) }
        let joinedTags = tags.filter { $0.joined == true }.map { $0.joinedName ?? $0.name }.filter { !joinedNames.contains($0.lowercased()) }
        let riders = crewNames + joinedTags
        return VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Rode with")
            VStack(alignment: .leading, spacing: 14) {
                if let by = day.taggedBy {
                    Text("Added from \(by)'s tag. These are \(by)'s numbers.").font(.subheadline).foregroundStyle(Brand.label)
                } else if riders.isEmpty && invited.isEmpty {
                    Text("Tag the friends you skied with, even if they're not on SnowWay. They get a text with your day, and once they're in, your days show up together.")
                        .font(.subheadline).foregroundStyle(Brand.label)
                }
                if !riders.isEmpty || !invited.isEmpty {
                    FlowLayout(spacing: 8, lineSpacing: 8) {
                        ForEach(riders, id: \.self) { n in riderChip(n, invited: false) }
                        ForEach(invited, id: \.token) { t in riderChip(t.name, invited: true) }
                    }
                }
                if day.taggedBy == nil {
                    Button { tagging = true; Analytics.capture("ski_day_tag", ["tagged": tags.count]) } label: {
                        Label(riders.isEmpty && invited.isEmpty ? "Add who you rode with" : "Add someone else", systemImage: "person.badge.plus")
                            .font(.headline).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(20)
        }
    }

    private func riderChip(_ name: String, invited: Bool) -> some View {
        HStack(spacing: 8) {
            Text(String(name.prefix(1)).uppercased()).font(.caption.weight(.heavy)).foregroundStyle(invited ? .white : Brand.ink)
                .frame(width: 28, height: 28).background(invited ? Color.white.opacity(0.14) : Brand.ice, in: Circle())
            Text(name).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
            if invited { Text("invited").font(.caption.weight(.semibold)).foregroundStyle(Brand.muted) }
        }
        .padding(.leading, 4).padding(.trailing, 12).padding(.vertical, 4)
        .background(.white.opacity(invited ? 0.05 : 0.1), in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(invited ? 0.18 : 0), style: StrokeStyle(lineWidth: 1, dash: invited ? [3, 3] : [])))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(invited ? "\(name), invited" : name)
    }

    // The share picture, redrawn when the trail map or the people you rode with arrive.
    private func renderShare() {
        guard day.taggedBy == nil else { return } // a friend's numbers: share text only
        var current = day
        current.rodeWith = rodeWith ?? day.rodeWith
        current.tags = tags
        shareImage = DayShareCard.render(current, resort: resortMap, milestone: milestone)
        if let milestone { Analytics.capture("milestone_shown", ["kind": milestone.kind]) }
        #if DEBUG
        // SNOWWAY_SHARECARD=1 writes the picture out for a look: the path is printed to the console.
        if ProcessInfo.processInfo.environment["SNOWWAY_SHARECARD"] != nil, resortMap != nil, let png = shareImage?.pngData() {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("snowway-day-card.png")
            try? png.write(to: url)
            print("SNOWWAY_SHARECARD \(url.path)")
        }
        #endif
    }

    // Tags the friends haven't opened yet: ask whether they have now, and remember it on the day.
    private func refreshTags() async {
        let waiting = tags.filter { $0.joined != true }.map(\.token)
        guard !waiting.isEmpty, let status = await RideTagAPI.status(waiting) else { return }
        var any = false
        for i in tags.indices { if let s = status[tags[i].token], s.joined, tags[i].joined != true { tags[i].joined = true; tags[i].joinedName = s.name; any = true } }
        guard any else { return }
        var updated = SkiDayStore.all().first { $0.id == day.id } ?? day
        updated.tags = tags
        SkiDayStore.save(updated)
        changed()
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(day.resort ?? "\(day.sport.label) day").font(.largeTitle.weight(.heavy)).foregroundStyle(.white)
                        Text(day.start.formatted(.dateTime.weekday(.wide).month().day()) + " · " + day.sport.label)
                            .font(.subheadline).foregroundStyle(Brand.label)
                    }
                    if let milestone {
                        Label(milestone.title, systemImage: milestone.symbol)
                            .font(.subheadline.weight(.bold)).foregroundStyle(Brand.ink)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .topLeading, endPoint: .bottomTrailing), in: Capsule())
                            .accessibilityLabel("Milestone: \(milestone.title)")
                    }
                    if let paths = day.paths, !paths.isEmpty {
                        SkiDayMap(paths: paths, resort: resortMap, labels: true)
                            .frame(height: 360)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        Text(Units.verticalNumber(day.verticalM)).font(.snowNumber(64)).foregroundStyle(
                            LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                        Text("\(Units.verticalUnit) down").font(.title3.weight(.bold)).foregroundStyle(Brand.label)
                    }
                    DayStatStrip(day: day)
                    if day.taggedBy == nil { // a friend's tag has totals only: no runs or route to measure
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ReportTile(value: Units.speed(day.topSpeedMS), title: "Top speed")
                        ReportTile(value: day.runs.map(\.verticalM).max().map(Units.vertical) ?? "–", title: "Tallest run",
                                   detail: tallestName)
                        ReportTile(value: day.peakElevationM.map(Units.vertical) ?? "–", title: "Highest point")
                        ReportTile(value: day.runs.map(\.distanceM).max().map(Units.distance) ?? "–", title: "Longest run")
                    }
                    }
                    if let timeline = day.timeline, !timeline.isEmpty { DayTimeline(day: day, blocks: timeline).id("timeline") }
                    if !day.runs.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionLabel("Runs")
                            VStack(spacing: 0) {
                                ForEach(Array(day.runs.enumerated()), id: \.offset) { i, run in
                                    HStack(spacing: 10) {
                                        TrailBadge(difficulty: run.difficulty, number: i + 1)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(run.name ?? "Run \(i + 1)").font(.body.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                                            Text([run.start.formatted(date: .omitted, time: .shortened), run.lift.map { "from \($0)" }]
                                                .compactMap { $0 }.joined(separator: " · "))
                                                .font(.footnote).foregroundStyle(Brand.label).lineLimit(1)
                                        }
                                        Spacer()
                                        Text(Units.vertical(run.verticalM)).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                                        Text(Units.speed(run.topSpeedMS)).font(.subheadline).foregroundStyle(Brand.label).frame(width: 70, alignment: .trailing)
                                    }
                                    .padding(.horizontal, 14).padding(.vertical, 11)
                                    if i < day.runs.count - 1 { Divider().overlay(.white.opacity(0.08)).padding(.leading, 50) }
                                }
                            }
                            .glassCard(18)
                        }
                    }
                    rodeWithCard.id("rodewith")
                    if day.taggedBy == nil && !emailSaved {
                        // Right after a day on the mountain: the moment people care most about the next one.
                        EmailSignup(placement: "ski_day", title: "Where to ride next",
                                    detail: "Every Thursday: the resorts getting the most snow, so you know where your next powder day is. Unsubscribe anytime.")
                            .padding(16).glassCard(20)
                    }
                    if day.taggedBy == nil {
                        Label(day.savedToHealth ? "Saved to Apple Health" : "Not in Apple Health (turn it on in Settings > Health)",
                              systemImage: day.savedToHealth ? "heart.fill" : "heart.slash")
                            .font(.footnote.weight(.semibold)).foregroundStyle(day.savedToHealth ? Brand.ice : Brand.muted)
                    }
                    if let shareImage {
                        // The picture plus a line with the link: the picture travels, the link brings people back.
                        ShareLink(item: Image(uiImage: shareImage),
                                  message: Text("\(milestone.map { "\($0.title)! " } ?? "")\(Units.vertical(day.verticalM)) at \(day.resort ?? "the mountain") today. Tracked with SnowWay https://snowway.app/app?utm_source=share&utm_campaign=ski_day"),
                                  preview: SharePreview(day.resort ?? "My ski day", image: Image(uiImage: shareImage))) {
                            Label("Share your day", systemImage: "square.and.arrow.up").font(.headline)
                                .frame(maxWidth: .infinity).padding(.vertical, 8)
                        }
                        .glassButton()
                        .simultaneousGesture(TapGesture().onEnded { Analytics.capture("ski_day_share", ["picture": true]) })
                    } else {
                        ShareLink(item: "\(day.resort ?? "\(day.sport.label) day"): \(Units.vertical(day.verticalM)) of vertical, \(day.runCount) runs, top speed \(Units.speed(day.topSpeedMS)). Tracked with SnowWay https://snowway.app") {
                            Label("Share your day", systemImage: "square.and.arrow.up").font(.headline)
                                .frame(maxWidth: .infinity).padding(.vertical, 8)
                        }
                        .glassButton()
                    }
                    Button("Delete this day", role: .destructive) { confirmDelete = true }
                        .font(.footnote).frame(maxWidth: .infinity)
                }
                .padding()
                .readableColumn(560)
            }
            .background { SkyBackground(mood: .bluebird, height: 360).ignoresSafeArea() }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .task {
                if let slug = day.resortSlug { resortMap = await ResortTrailMap.load(slug) }
                renderShare()
            }
            .onChange(of: rodeWith) { renderShare() }
            .onChange(of: tags) { renderShare() }
            .task { // who you rode with: friends may have saved their day since this one
                rodeWith = day.rodeWith
                tags = day.tags ?? []
                await refreshTags()
                if let rode = await CrewDays.share(day) {
                    rodeWith = rode
                    var updated = SkiDayStore.all().first { $0.id == day.id } ?? day
                    updated.rodeWith = rode; updated.sharedWithCrews = true
                    SkiDayStore.save(updated)
                }
            }
            .sheet(isPresented: $tagging) {
                TagFriendSheet(day: day) { tag in
                    tags.removeAll { $0.token == tag.token }
                    tags.append(tag)
                    var updated = SkiDayStore.all().first { $0.id == day.id } ?? day
                    updated.tags = tags
                    SkiDayStore.save(updated)
                    changed()
                }
            }
            #if DEBUG
            .task { // SNOWWAY_SCROLL=day: screenshots of the lower half; =rodewith: the Rode with card
                let env = ProcessInfo.processInfo.environment
                // Tests: SNOWWAY_TAG=Sam tags a friend as if the text went out; SNOWWAY_SHEET=tag opens the tag sheet.
                if let friend = env["SNOWWAY_TAG"], !(day.tags ?? []).contains(where: { $0.name == friend }) {
                    let (made, _) = await RideTagAPI.create(name: friend, myName: Profile.shared.name.isEmpty ? "Justin" : Profile.shared.name, day: day)
                    if let made {
                        print("SNOWWAY_TAG_TOKEN \(made.tag.token)")
                        tags.append(made.tag)
                        var updated = SkiDayStore.all().first { $0.id == day.id } ?? day
                        updated.tags = tags; SkiDayStore.save(updated)
                    }
                }
                if env["SNOWWAY_SHEET"] == "tag" { try? await Task.sleep(for: .seconds(1)); tagging = true }
                if env["SNOWWAY_SCROLL"] == "day" {
                    try? await Task.sleep(for: .seconds(1.5)); withAnimation { reader.scrollTo("timeline", anchor: .top) }
                }
                if env["SNOWWAY_SCROLL"] == "rodewith" {
                    try? await Task.sleep(for: .seconds(2)); withAnimation { reader.scrollTo("rodewith", anchor: .center) }
                }
            }
            #endif
            }
            .confirmationDialog("Delete this day?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) { SkiDayStore.delete(day); changed(); dismiss() }
            } message: { Text("It's removed from SnowWay. A copy saved to Apple Health stays there.") }
            .onAppear { Analytics.screen("ski_day") }
        }
        .tint(.white)
        .preferredColorScheme(.dark)
    }
}

// Before the system asks for location (and Health): one screen, one Continue button (Apple 5.1.1(iv)).
struct TrackPermissionView: View {
    let done: () -> Void
    @State private var working = false

    // What you get at the end of the day, so the ask has a picture (marked as an example).
    private var exampleDay: some View {
        let runs: [Double] = [0.55, 0.8, 0.45, 1, 0.7, 0.9, 0.6, 0.85, 0.5, 0.75, 0.95]
        return VStack(alignment: .leading, spacing: 12) {
            Text("Example ski day").font(.caption.weight(.bold)).foregroundStyle(Brand.label).textCase(.uppercase)
            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text("14,108").font(.snowNumber(44))
                    .foregroundStyle(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                Text("ft down").font(.headline).foregroundStyle(Brand.label)
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    Text("11 runs").font(.subheadline.weight(.bold)).foregroundStyle(.white)
                    Text("Top 41 mph").font(.footnote).foregroundStyle(Brand.label)
                }
            }
            HStack(alignment: .bottom, spacing: 5) {
                ForEach(runs.indices, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(LinearGradient(colors: [Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                        .frame(height: 48 * runs[i])
                }
            }
            .frame(height: 48, alignment: .bottom)
        }
        .padding(16)
        .glassCard(22)
        .padding(.top, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Example ski day: 14,108 feet down, 11 runs, top speed 41 miles an hour.")
    }

    var body: some View {
        VStack(spacing: 22) {
            Image(systemName: "figure.skiing.downhill").font(.system(size: 54)).foregroundStyle(Brand.snow).padding(.top, 40)
            Text("Count every run").font(.largeTitle.weight(.heavy)).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 14) {
                Label("Your location records your runs, even with the screen off. It stays on your phone.", systemImage: "location.fill")
                Label("Apple Health saves each day as a workout with its route.", systemImage: "heart.fill")
                Label("Motion and the barometer count your vertical.", systemImage: "barometer")
            }
            .font(.subheadline).foregroundStyle(.white)
            exampleDay
            Spacer()
            // Apple's Health sheet has two steps people miss (its Allow stays gray until a choice is made).
            Text("Next, Apple asks two quick things: turn on the switches, then pick All Recorded Data and tap Allow.")
                .font(.footnote).foregroundStyle(Brand.muted).multilineTextAlignment(.center)
            Button {
                working = true
                Task {
                    UserDefaults.standard.set(true, forKey: "snowway.track.asked")
                    // Location first; wait for the answer before Apple's Health sheet, so the two never collide.
                    if TrackRecorder.shared.locationUndecided {
                        TrackRecorder.shared.askLocation()
                        for _ in 0..<240 where TrackRecorder.shared.locationUndecided { try? await Task.sleep(for: .milliseconds(250)) }
                    }
                    _ = await SkiHealth.requestAccess()
                    working = false
                    done()
                }
            } label: { Text("Continue") }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(working)
        }
        .padding(24)
        .background { SkyBackground(mood: .bluebird, height: 420).ignoresSafeArea() }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .interactiveDismissDisabled()
    }
}

// The day on a map: runs in cyan, lifts in white dashes, everything else faint; live, it follows you.
struct SkiDayMap: View {
    let paths: [SkiPath]
    var resort: ResortTrailMap? = nil // the mountain's own lifts and trails, drawn underneath
    var live = false
    var labels = false                // lift names (the day screen; the live card stays clean)
    @State private var position: MapCameraPosition = .automatic

    var body: some View {
        Map(position: $position) {
            if let resort {
                ForEach(Array(resort.runs.enumerated()), id: \.offset) { _, run in
                    TrailStyle.polyline(run.coordinates, difficulty: run.difficulty)
                }
                ForEach(Array(resort.lifts.enumerated()), id: \.offset) { _, lift in
                    MapPolyline(coordinates: lift.coordinates).stroke(.white.opacity(0.55), lineWidth: 1.5)
                }
                if labels {
                    ForEach(Array(resort.lifts.enumerated()), id: \.offset) { _, lift in
                        if let name = lift.name, let mid = lift.coordinates.dropFirst(lift.coordinates.count / 2).first {
                            Annotation("", coordinate: mid) {
                                Text(name).font(.system(size: 10, weight: .bold)).foregroundStyle(.white)
                                    .padding(.horizontal, 5).padding(.vertical, 2)
                                    .background(.black.opacity(0.55), in: Capsule())
                            }
                        }
                    }
                }
            }
            ForEach(Array(paths.enumerated()), id: \.offset) { _, p in
                let coords = p.points.map { CLLocationCoordinate2D(latitude: $0[0], longitude: $0[1]) }
                switch p.kind {
                case "run":
                    MapPolyline(coordinates: coords).stroke(Brand.snow, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                case "lift":
                    MapPolyline(coordinates: coords).stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [6, 5]))
                default:
                    MapPolyline(coordinates: coords).stroke(Brand.ice.opacity(0.5), lineWidth: 2.5)
                }
            }
            if live { UserAnnotation() }
        }
        .mapStyle(.standard(elevation: .realistic, emphasis: .muted, pointsOfInterest: .excludingAll))
        .mapControls { if live { MapUserLocationButton() } }
        .onAppear {
            if live { position = .userLocation(followsHeading: false, fallback: .automatic) }
            else if let rect = dayRect { position = .rect(rect) } // your day, not the whole resort
        }
        .overlay(alignment: .bottomTrailing) { // ODbL attribution for the trail data
            if resort != nil {
                Text("Trails © OpenStreetMap").font(.system(size: 9, weight: .medium)).foregroundStyle(.white.opacity(0.6))
                    .padding(.horizontal, 6).padding(.vertical, 3).background(.black.opacity(0.35), in: Capsule()).padding(6)
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityLabel("Map of your day: \(paths.filter { $0.kind == "run" }.count) runs")
    }

    private var dayRect: MKMapRect? {
        let pts = paths.flatMap(\.points).map { MKMapPoint(CLLocationCoordinate2D(latitude: $0[0], longitude: $0[1])) }
        guard let first = pts.first else { return nil }
        var rect = MKMapRect(origin: first, size: .init(width: 0, height: 0))
        for p in pts.dropFirst() { rect = rect.union(MKMapRect(origin: p, size: .init(width: 0, height: 0))) }
        let pad = max(rect.width, rect.height, 800) * 0.2
        return rect.insetBy(dx: -pad, dy: -pad)
    }
}

// Trail colors as people know them: green circle, blue square, black diamond (orange for off-piste/freeride).
enum TrailStyle {
    static func color(_ difficulty: String?) -> Color {
        switch difficulty {
        case "novice", "easy": Color(red: 0.30, green: 0.80, blue: 0.40)
        case "intermediate": Color(red: 0.25, green: 0.55, blue: 1.0)
        case "advanced", "expert", "extreme": .black
        case "freeride": .orange
        default: .gray
        }
    }

    @MapContentBuilder
    static func polyline(_ coords: [CLLocationCoordinate2D], difficulty: String?) -> some MapContent {
        if ["advanced", "expert", "extreme"].contains(difficulty ?? "") { // black needs a light edge on a dark map
            MapPolyline(coordinates: coords).stroke(.white.opacity(0.35), lineWidth: 3.5)
        }
        MapPolyline(coordinates: coords).stroke(color(difficulty).opacity(0.85), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
    }
}

// The run's number on its trail color and shape, like the signs on the mountain.
struct TrailBadge: View {
    let difficulty: String?
    let number: Int

    var body: some View {
        ZStack {
            shape.fill(difficulty == nil ? Color.white.opacity(0.08) : TrailStyle.color(difficulty))
            if ["advanced", "expert", "extreme"].contains(difficulty ?? "") { shape.stroke(.white.opacity(0.5), lineWidth: 1) }
            Text("\(number)").font(.snowNumber(13, weight: .bold))
                .foregroundStyle(difficulty == nil ? Brand.muted : .white)
        }
        .frame(width: 30, height: 30)
        .accessibilityLabel("Run \(number)\(difficulty.map { ", \($0)" } ?? "")")
    }

    private var shape: AnyShape {
        switch difficulty {
        case "intermediate": AnyShape(RoundedRectangle(cornerRadius: 5))
        case "advanced", "expert", "extreme": AnyShape(Diamond())
        default: AnyShape(Circle())
        }
    }
}

struct Diamond: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.midX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
            p.addLine(to: CGPoint(x: r.midX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.midY)); p.closeSubpath()
        }
    }
}

// Runs, distance and time in one strip, like the top of a race result.
struct DayStatStrip: View {
    let day: SkiDay
    var body: some View {
        HStack(spacing: 0) {
            item("\(day.runCount)", day.runCount == 1 ? "run" : "runs")
            Divider().frame(height: 34).overlay(.white.opacity(0.15))
            if day.taggedBy == nil { item(Units.distance(day.movedM ?? day.skiDistanceM), "distance") }
            else { item(Units.speed(day.topSpeedMS), "top speed") }
            Divider().frame(height: 34).overlay(.white.opacity(0.15))
            item(Units.duration(day.end.timeIntervalSince(day.start)), "on the mountain")
        }
        .padding(.vertical, 12)
        .glassCard(18)
    }
    private func item(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.snowNumber(22, weight: .bold)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.caption.weight(.semibold)).foregroundStyle(Brand.label).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

// Where the day went: minutes riding, on lifts and resting, and the day as one bar in order.
struct DayTimeline: View {
    let day: SkiDay
    let blocks: [SkiDay.Block]

    private func total(_ kinds: Set<String>) -> Double {
        blocks.filter { kinds.contains($0.kind) }.reduce(0) { $0 + $1.end.timeIntervalSince($1.start) }
    }
    static func color(_ kind: String) -> Color {
        switch kind {
        case "run": Brand.snow
        case "lift": .white.opacity(0.55)
        case "liftLine": Color(red: 1.0, green: 0.72, blue: 0.3)
        default: .white.opacity(0.12)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionLabel("Your day")
            HStack(spacing: 0) {
                part("figure.skiing.downhill", "Riding", total(["run"]), Brand.snow)
                part("cablecar.fill", "Lifts", total(["lift"]), .white.opacity(0.75))
                part("hourglass", "In line", total(["liftLine"]), Color(red: 1.0, green: 0.72, blue: 0.3))
                part("cup.and.saucer.fill", "Resting", total(["idle", "transport"]), Brand.label)
            }
            GeometryReader { geo in
                let start = blocks.first!.start, span = max(1, blocks.last!.end.timeIntervalSince(start))
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.06))
                    ForEach(Array(blocks.enumerated()), id: \.offset) { _, b in
                        Rectangle().fill(Self.color(b.kind))
                            .frame(width: max(2, geo.size.width * b.end.timeIntervalSince(b.start) / span))
                            .offset(x: geo.size.width * b.start.timeIntervalSince(start) / span)
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: 14)
            HStack {
                Text(blocks.first!.start.formatted(date: .omitted, time: .shortened))
                Spacer()
                Text(blocks.last!.end.formatted(date: .omitted, time: .shortened))
            }
            .font(.caption2.weight(.semibold)).foregroundStyle(Brand.muted)
        }
        .padding(16)
        .glassCard(20)
        .accessibilityElement(children: .combine)
    }

    private func part(_ symbol: String, _ label: String, _ seconds: Double, _ tint: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: symbol).font(.headline).foregroundStyle(tint)
                .frame(width: 40, height: 40).background(tint.opacity(0.16), in: Circle())
            Text(Units.duration(seconds)).font(.snowNumber(16, weight: .bold)).foregroundStyle(.white)
            Text(label).font(.caption2.weight(.semibold)).foregroundStyle(Brand.label)
        }
        .frame(maxWidth: .infinity)
    }
}

// The picture people send after a day: story size (1080 x 1920), the route drawn over the resort's own trails like a
// poster, the big vertical number and the day's stats. Drawn with Canvas (MapKit can't be rendered to an image).
struct DayShareCard: View {
    let day: SkiDay
    var resort: ResortTrailMap?
    var milestone: Milestone?
    static let size = CGSize(width: 360, height: 640) // points; rendered at 3x

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image("IconCyan").resizable().frame(width: 26, height: 26).clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                Text("SNOWWAY").font(.system(size: 13, weight: .heavy)).tracking(2).foregroundStyle(.white)
                Spacer()
                Text(day.start.formatted(.dateTime.month(.abbreviated).day().year())).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.6))
            }
            if let milestone {
                Label(milestone.title, systemImage: milestone.symbol).font(.system(size: 13, weight: .heavy)).foregroundStyle(Brand.ink)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .topLeading, endPoint: .bottomTrailing), in: Capsule())
                    .padding(.top, 18)
            }
            Text(day.resort ?? "\(day.sport.label) day").font(.system(size: 30, weight: .heavy)).foregroundStyle(.white)
                .lineLimit(2).minimumScaleFactor(0.6).padding(.top, milestone == nil ? 22 : 10)
            Text(day.start.formatted(.dateTime.weekday(.wide)) + " · " + day.sport.label)
                .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white.opacity(0.6)).padding(.top, 2)
            DayRouteArt(day: day, resort: resort).frame(maxWidth: .infinity).frame(height: 250)
                .mask(RadialGradient(colors: [.black, .black, .clear], center: .center, startRadius: 0, endRadius: 210))
                .padding(.vertical, 14)
            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text(Units.verticalNumber(day.verticalM)).font(.system(size: 64, weight: .heavy, design: .rounded)).monospacedDigit()
                    .foregroundStyle(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                    .shadow(color: Brand.snow.opacity(0.45), radius: 14, y: 3)
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text("\(Units.verticalUnit) down").font(.system(size: 17, weight: .bold)).foregroundStyle(.white.opacity(0.65))
            }
            HStack(spacing: 0) {
                stat("\(day.runCount)", day.runCount == 1 ? "run" : "runs")
                stat(Units.speedNumber(day.topSpeedMS), "top \(Units.speedUnit)")
                stat(Units.distance(day.movedM ?? day.skiDistanceM), "distance")
            }
            .padding(.vertical, 12)
            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .padding(.top, 10)
            if let names = riders, !names.isEmpty {
                Text("Rode with " + ListFormatter.localizedString(byJoining: names))
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(Brand.ice).lineLimit(1).minimumScaleFactor(0.7).padding(.top, 12)
            }
            Spacer(minLength: 8)
            HStack {
                Text("Tracked with SnowWay").font(.system(size: 12, weight: .bold)).foregroundStyle(.white.opacity(0.8))
                Spacer()
                Text("snowway.app").font(.system(size: 12, weight: .bold)).foregroundStyle(Brand.snow)
            }
        }
        .padding(24)
        .frame(width: Self.size.width, height: Self.size.height)
        .background {
            ZStack {
                LinearGradient(colors: [Color(red: 22 / 255, green: 60 / 255, blue: 110 / 255), Brand.ink, Color(red: 8 / 255, green: 12 / 255, blue: 24 / 255)],
                               startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [Brand.snow.opacity(0.18), .clear], center: .init(x: 0.5, y: 0.42), startRadius: 10, endRadius: 260)
            }
        }
        .environment(\.colorScheme, .dark)
    }

    // Crew members and friends who joined: first names only, never more than three.
    private var riders: [String]? {
        let joined = (day.tags ?? []).filter { $0.joined == true }.map { $0.joinedName ?? $0.name }
        let all = (day.rodeWith ?? []) + joined
        var seen = Set<String>()
        let names = all.filter { seen.insert($0.lowercased()).inserted }.map { $0.components(separatedBy: " ").first ?? $0 }
        return names.count > 3 ? Array(names.prefix(3)) + ["\(names.count - 3) more"] : names
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 1) {
            Text(value).font(.system(size: 20, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.6)).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    @MainActor static func render(_ day: SkiDay, resort: ResortTrailMap?, milestone: Milestone? = nil) -> UIImage? {
        let renderer = ImageRenderer(content: DayShareCard(day: day, resort: resort, milestone: milestone))
        renderer.scale = 3
        return renderer.uiImage
    }
}

// The day's route as line art: the resort's trails faint underneath, lifts dashed, your runs glowing cyan.
struct DayRouteArt: View {
    let day: SkiDay
    var resort: ResortTrailMap?

    var body: some View {
        Canvas { ctx, size in
            let pieces = day.paths ?? (day.route.isEmpty ? [] : [SkiPath(kind: "run", points: day.route)])
            let mine = pieces.flatMap(\.points)
            guard mine.count > 1 else { return }
            // Fit the day's own points (not the whole resort), north up, with a little room around them.
            let lats = mine.map { $0[0] }, lngs = mine.map { $0[1] }
            let midLat = (lats.min()! + lats.max()!) / 2
            let kx = cos(midLat * .pi / 180)
            let w = max((lngs.max()! - lngs.min()!) * kx, 0.002), h = max(lats.max()! - lats.min()!, 0.002)
            let scale = min(size.width / w, size.height / h) * 0.86
            let cx = (lngs.min()! + lngs.max()!) / 2, cy = midLat
            func pt(_ p: [Double]) -> CGPoint {
                CGPoint(x: size.width / 2 + (p[1] - cx) * kx * scale, y: size.height / 2 - (p[0] - cy) * scale)
            }
            func path(_ points: [[Double]]) -> Path {
                var p = Path()
                for (i, q) in points.enumerated() { i == 0 ? p.move(to: pt(q)) : p.addLine(to: pt(q)) }
                return p
            }
            var clip = ctx
            clip.clip(to: Path(CGRect(origin: .zero, size: size)))
            if let resort {
                for run in resort.runs {
                    let color = ["advanced", "expert", "extreme"].contains(run.difficulty ?? "") ? Color.white : TrailStyle.color(run.difficulty)
                    clip.stroke(path(run.points), with: .color(color.opacity(0.22)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))
                }
                for lift in resort.lifts {
                    clip.stroke(path(lift.points), with: .color(.white.opacity(0.28)), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                }
            }
            for piece in pieces where piece.kind == "lift" {
                clip.stroke(path(piece.points), with: .color(.white.opacity(0.75)), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [5, 4]))
            }
            for piece in pieces where piece.kind == "run" {
                let p = path(piece.points)
                clip.stroke(p, with: .color(Brand.snow.opacity(0.35)), style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))
                clip.stroke(p, with: .color(Brand.ice), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
            }
        }
        .accessibilityHidden(true)
    }
}


// The App Store rating ask, after a happy moment: closing a ski day's summary, a powder alert's resort after 10
// seconds of reading, or turning on a new powder alert. Apple decides whether to show it, at most 3 times a year, and
// never in TestFlight. Not before the 3rd time the app opens, and at most once every 60 days (shared with the web
// pages' ask). still: checked after the wait, so someone who moved on isn't interrupted.
enum AppReview {
    static func ask(from: String = "ski_day", after delay: Double = 0.6, still: (@MainActor () -> Bool)? = nil) {
        let defaults = UserDefaults.standard
        guard defaults.integer(forKey: "snowway.sessions") >= 3,
              Date().timeIntervalSince1970 - defaults.double(forKey: "snowway.reviewAskedAt") > 60 * 60 * 24 * 60 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            if let still, !MainActor.assumeIsolated(still) { return } // they moved on
            guard let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene else { return }
            defaults.set(Date().timeIntervalSince1970, forKey: "snowway.reviewAskedAt")
            AppStore.requestReview(in: scene)
            Analytics.capture("review_asked", ["from": from])
        }
    }
}


// A day worth celebrating: the season's first day, day 10, 25, 50 or 100, crossing a season vertical mark, or your
// fastest day yet. One per day (the biggest), shown on the day and printed on its share picture.
struct Milestone: Equatable {
    let kind: String
    let title: String
    let symbol: String

    static func `for`(_ day: SkiDay, in all: [SkiDay]) -> Milestone? {
        let start = SeasonSummary.seasonStart(day.start)
        let mine = all.filter { $0.taggedBy == nil }
        let season = mine.filter { $0.start >= start && $0.start <= day.start }.sorted { $0.start < $1.start }
        guard let index = season.firstIndex(where: { $0.id == day.id }) else { return nil }
        let n = index + 1
        let label = SeasonSummary.label(start)
        // Season vertical marks: 100,000 ft and up, or 25,000 m and up.
        let before = season.prefix(index).reduce(0) { $0 + $1.verticalM }
        let after = before + day.verticalM
        let marks: [Double] = Units.imperial ? [100_000, 250_000, 500_000, 1_000_000].map { $0 / 3.28084 } : [25_000, 50_000, 100_000, 250_000]
        if let mark = marks.last(where: { before < $0 && after >= $0 }) {
            let text = Units.imperial ? "\(Int((mark * 3.28084).rounded()).formatted()) ft" : "\(Int(mark.rounded()).formatted()) m"
            return Milestone(kind: "vertical", title: "\(text) this season", symbol: "mountain.2.fill")
        }
        if [100, 50, 25, 10].contains(n) { return Milestone(kind: "days_\(n)", title: "Day \(n) of the season", symbol: "flag.checkered") }
        if n == 1 { return Milestone(kind: "first_day", title: "First day of \(label)", symbol: "snowflake") }
        let earlier = mine.filter { $0.start < day.start && $0.id != day.id }
        if earlier.count >= 3, day.topSpeedMS > (earlier.map(\.topSpeedMS).max() ?? .infinity), day.topSpeedMS > 5 {
            return Milestone(kind: "fastest", title: "Fastest day yet: \(Units.speed(day.topSpeedMS))", symbol: "bolt.fill")
        }
        return nil
    }
}
