import Charts
import SafariServices
import SwiftUI

// One resort's forecast, native: the week's total up top, 14 days of snow as a chart, then day by day.
struct ResortDetailView: View {
    let slug: String
    @State private var forecast: ResortForecast?

    // A resort opened before shows its saved forecast before the first frame (no loading state).
    init(slug: String) {
        self.slug = slug
        let saved = SavedCopy.read(ResortForecast.self, "forecast-\(slug)")
        _forecast = State(initialValue: saved)
        _shown = State(initialValue: saved?.next7DaysIn ?? 0)
    }
    @State private var failed = false
    @State private var summit = false
    @State private var stayURL: URL?
    @State private var outside: URL? // flights and the resort's own report, in the in-app browser
    @State private var showingGear = false
    @State private var showPlus = false
    @State private var showPlusForecast = false
    @State private var pickingAirport = false
    @AppStorage(HomeAirport.key) private var homeAirport = ""
    @State private var alertOn = false
    @State private var alertBusy = false
    @State private var alertDenied = false
    @State private var alertFailed = false
    @State private var shown = 0 // the big number counts up from 0
    @State private var selected: SnowDay? // the day under your finger on the chart
    @State private var rumbled = false
    @State private var offline = false
    @State private var scrubbed = false
    @AppStorage("snowway.emailSaved") private var emailSaved = false
    @Namespace private var rotor
    private var seen: PowderRow? { SeenRows.bySlug[slug] }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            if let f = forecast {
                if sizeClass == .regular {
                    // iPad: the forecast on the left, day by day beside it.
                    HStack(alignment: .top, spacing: 28) {
                        VStack(alignment: .leading, spacing: 20) {
                            header(f)
                            headline(f)
                            chart(f)
                            facts(f)
                            actions(f).id("actions")
                        }
                        .frame(maxWidth: .infinity)
                        VStack(alignment: .leading, spacing: 20) {
                            hourly(f)
                            dayList(f)
                            snowReport(f)
                            gettingThere(f)
                            footer(f)
                        }
                        .frame(width: 360)
                        .padding(.top, 8)
                    }
                    .padding(24)
                    .readableColumn(1100)
                } else {
                    VStack(alignment: .leading, spacing: 20) {
                        if offline { OfflineNote(since: NativeAPI.parseStamp(f.updatedAt)) }
                        header(f)
                        headline(f)
                        chart(f)
                        facts(f)
                        actions(f).id("actions")
                        hourly(f)
                        dayList(f)
                        snowReport(f).id("report")
                        gettingThere(f)
                        footer(f)
                    }
                    .padding()
                }
            } else if failed {
                WaitingForConnection(what: "this forecast", rows: 5) { await load() }.padding(.top, 20)
            } else {
                VStack(alignment: .leading, spacing: 20) {
                    if let seen {
                        // What the list already knew, so the zoom lands on a real screen.
                        Text(seen.region).font(.subheadline).foregroundStyle(Brand.label)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(seen.week.inches)
                                .font(.snowNumber(96))
                                .foregroundStyle(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                                .shadow(color: Brand.snow.opacity(0.35), radius: 24, y: 6)
                            Text("next 7 days").font(.title3.weight(.bold)).foregroundStyle(.white)
                        }
                    } else {
                        LoadingBlock(height: 18, radius: 9).frame(width: 180)
                        LoadingBlock(height: 96, radius: 20).frame(width: 170)
                    }
                    LoadingBlock(height: 16, radius: 8)
                    LoadingBlock(height: 210, radius: 16)
                    LoadingBlock(height: 64, radius: 20)
                }
                .padding()
                .accessibilityElement()
                .accessibilityLabel("Loading the forecast")
            }
        }
        #if DEBUG
        .task(id: forecast?.slug) {
            // Screenshots: SNOWWAY_SCRUB=4 shows day 4 as if a finger were on it; SNOWWAY_SCROLL=actions scrolls down.
            guard let f = forecast else { return }
            let env = ProcessInfo.processInfo.environment
            if let i = env["SNOWWAY_SCRUB"].flatMap(Int.init), i < f.days.count { selected = f.snowDays(summit: false)[i] }
            if let target = env["SNOWWAY_SCROLL"] { try? await Task.sleep(for: .seconds(1)); proxy.scrollTo(target, anchor: .top) }
            if env["SNOWWAY_SHEET"] == "gear" { try? await Task.sleep(for: .seconds(1)); showingGear = true } // screenshots
        }
        #endif
        }
        .background { SkyBackground(mood: forecast?.mood ?? seen?.mood ?? .cloudy).ignoresSafeArea() }
        .navigationTitle(forecast?.name ?? seen?.name ?? "")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            if let f = forecast {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: NativeAPI.shareURL("/resorts/\(f.slug)"),
                              message: Text(shareLine(f))) { Image(systemName: "square.and.arrow.up") }
                        .accessibilityLabel("Share \(f.name)'s forecast")
                }
            }
        }
        .tint(.white)
        .refreshable { await load(force: true) }
        .onReceive(NotificationCenter.default.publisher(for: .snowWayReconnect)) { _ in
            if offline { Task { await load() } }
        }
        .task { await load() }
        .task { await loadAlert() }
        .sensoryFeedback(.success, trigger: alertOn) { _, on in on }
        .sheet(item: $stayURL) { url in SafariSheet(url: url).ignoresSafeArea() }
        .sheet(item: $outside) { url in SafariSheet(url: url).ignoresSafeArea() }
        .sheet(isPresented: $showPlus) { PlusSheet(from: "alerts_limit") }
        .sheet(isPresented: $showPlusForecast) { PlusSheet(from: "forecast_hourly") }
        .sheet(isPresented: $showingGear) {
            if let f = forecast, let gear = f.gear { GearSheet(resort: f.name, slug: f.slug, gear: gear) }
        }
        .sheet(isPresented: $pickingAirport) { AirportPicker() }
        .sensoryFeedback(.selection, trigger: summit)
        .onChange(of: selected) { _, day in
            guard day != nil, !scrubbed, let f = forecast else { return }
            scrubbed = true
            Analytics.capture("chart_scrubbed", ["resort": f.slug, "screen": "resort"])
        }
    }

    @ViewBuilder private func footer(_ f: ResortForecast) -> some View {
        // A real row, the same size as Flights: what to bring for this week's weather, in a native sheet.
        Button {
            if f.gear != nil { showingGear = true } else { AppShell.openWeb("/resorts/\(f.slug)") }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "backpack.fill").font(.title3).foregroundStyle(.white).frame(width: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Gear for this week").font(.body.weight(.semibold)).foregroundStyle(.white)
                    Text(f.gear?.sets.first?.title ?? "What to bring this week").font(.footnote).foregroundStyle(Brand.label).lineLimit(1)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Brand.muted)
            }
            .padding(16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .glassCard(22)
        UpdatedLine(date: NativeAPI.parseStamp(f.updatedAt)).frame(maxWidth: .infinity)
    }

    private func load(force: Bool = false) async {
        do {
            let f = try await NativeAPI.forecast(slug, force: force)
            forecast = f
            failed = false
            offline = false
            let target = f.next7DaysIn ?? 0
            if !rumbled {
                rumbled = true
                StormRumble.play(inches: target)
                Analytics.screen("resort", ["resort": f.slug, "week_in": target, "storm_card": f.stormStay != nil])
            }
            if reduceMotion || shown == target || seen?.week == target { shown = target } else {
                shown = shown > 0 ? shown : (seen?.week ?? 0) // count from what's on screen, never back down to 0
                withAnimation(.snappy(duration: 0.9)) { shown = target }
            }
        } catch is CancellationError {
        } catch {
            // Offline: show the copy saved the last time this resort opened, if there is one.
            if forecast != nil {
                offline = true // the saved copy is already on screen
            } else if let saved = SavedCopy.read(ResortForecast.self, "forecast-\(slug)") {
                forecast = saved
                shown = saved.next7DaysIn ?? 0
                offline = true
            } else if forecast == nil {
                failed = true
            }
        }
    }

    private func loadAlert() async {
        #if DEBUG
        if ProcessInfo.processInfo.environment["SNOWWAY_DEMO_ALERTS"] == "full" { alertOn = true; return } // screenshots
        #endif
        guard NativeAlerts.token != nil else { return }
        let alerts = await NativeAlerts.current()
        var id = forecast?.id
        if id == nil { id = (try? await NativeAPI.forecast(slug))?.id }
        if let id { alertOn = alerts.contains { $0.resortId == id } }
    }

    private func toggleAlert(_ f: ResortForecast) {
        guard let id = f.id else { return }
        alertBusy = true
        alertFailed = false
        Task {
            if alertOn {
                if await NativeAlerts.turnOff(.init(resortId: id, crewToken: nil, thresholdInches: nil, label: "")) { // the website's switch follows
                    NativeAlerts.resortAlertCount = max(0, NativeAlerts.resortAlertCount - 1)
                    withAnimation(.snappy) { alertOn = false }
                } else {
                    alertFailed = true
                }
            } else if !NativeAlerts.canAddResortAlert {
                PlusStore.gate("alerts_limit")
                showPlus = true // a 4th resort: Plus follows every resort
            } else if await NativeAlerts.enable(resortId: id) {
                NativeAlerts.resortAlertCount += 1
                if NativeAlerts.resortAlertCount > NativeAlerts.freeResortAlerts { Analytics.capture("plus_feature_used", ["feature": "extra_resort_alert"]) }
                withAnimation(.snappy) { alertOn = true }
                Analytics.capture("alert_turned_on", ["resort": f.slug, "from": "resort"])
            } else {
                alertDenied = await NativeAlerts.permission() == .denied
                alertFailed = !alertDenied // never a tap that does nothing: say it didn't work
            }
            alertBusy = false
        }
    }

    private func shareLine(_ f: ResortForecast) -> String {
        let week = f.next7DaysIn ?? 0
        return week > 0 ? "\(f.name): \(week)″ of snow in the next 7 days. Who's in?" : "Watching \(f.name) for the next storm."
    }

    // Region, passes, open or not.
    @ViewBuilder private func header(_ f: ResortForecast) -> some View {
        HStack(spacing: 8) {
            Text(f.region).foregroundStyle(Brand.label)
            ForEach(f.passes, id: \.self) { pass in
                Text(pass).font(.caption.weight(.bold)).padding(.horizontal, 8).padding(.vertical, 3)
                    .background(.white.opacity(0.1), in: Capsule())
            }
            if let status = f.status {
                Text(status).font(.caption.weight(.bold)).foregroundStyle(status == "Open" ? Color.green : Brand.label)
            }
        }
        .font(.subheadline)
    }

    // The week's total, or the day under your finger.
    private func weekTotal(_ f: ResortForecast) -> Int {
        summit ? Int(f.days.prefix(7).reduce(0) { $0 + ($1.summitIn ?? $1.snowIn) }.rounded()) : (f.next7DaysIn ?? 0)
    }

    @ViewBuilder private func headline(_ f: ResortForecast) -> some View {
        let week = weekTotal(f)
        let day = selected.flatMap { s in f.days.first { Calendar.current.isDate($0.day, inSameDayAs: s.date) } }
        VStack(alignment: .leading, spacing: 4) {
            Group {
                if let selected {
                    Text(selected.inches > 0 ? selected.inches.inchesText : "0″")
                        .contentTransition(.numericText(value: selected.inches))
                } else {
                    Text(shown.inches).contentTransition(.numericText(value: Double(shown)))
                }
            }
            .font(.snowNumber(96))
            .foregroundStyle(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
            .shadow(color: Brand.snow.opacity(0.35), radius: 24, y: 6)
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            if let day {
                Text(day.day.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                    .font(.title3.weight(.bold)).foregroundStyle(.white)
                Text([day.sky, day.highF.map { "\($0)° / \(day.lowF ?? $0)°" }, day.windMph.map { "wind \($0) mph" }].compactMap { $0 }.joined(separator: " · "))
                    .font(.subheadline).foregroundStyle(Brand.label)
            } else {
                Text("next 7 days\(summit ? " at the summit" : "")").font(.title3.weight(.bold)).foregroundStyle(.white)
                Text(timing(f, week: week)).font(.subheadline.weight(.medium)).foregroundStyle(Brand.label)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(.snappy(duration: 0.2), value: selected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(day.map { "\($0.day.formatted(.dateTime.weekday(.wide))): \($0.snowIn.inchesText) of snow" }
                            ?? "\(week) inches of snow in the next 7 days. \(timing(f, week: week))")
    }

    // The verdict plus when it lands: "Call in sick? Snow starts Tuesday around 2 PM."
    private func timing(_ f: ResortForecast, week: Int) -> String {
        var parts = [verdict(week)]
        if f.snowingNow == true {
            parts.append("Snowing now.")
        } else if let start = f.startsAt, start > .now {
            let day = Calendar.current.isDateInToday(start) ? "today" : Calendar.current.isDateInTomorrow(start) ? "tomorrow" : start.formatted(.dateTime.weekday(.wide))
            parts.append("Snow starts \(day) around \(start.formatted(.dateTime.hour()))".replacingOccurrences(of: "  ", with: " ") + ".")
        } else if let big = f.days.prefix(7).max(by: { $0.snowIn < $1.snowIn }), big.snowIn >= 1 {
            parts.append("Biggest day \(big.day.formatted(.dateTime.weekday(.wide))), \(big.snowIn.inchesText).")
        }
        return parts.joined(separator: " ")
    }

    private func verdict(_ inches: Int) -> String {
        switch inches {
        case 24...: "Call in sick?"
        case 12..<24: "Powder day incoming."
        case 6..<12: "Fresh snow on the way."
        case 1..<6: "A little fresh snow."
        default: "Bluebird week ahead."
        }
    }

    @ViewBuilder private func chart(_ f: ResortForecast) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SnowChart(days: f.snowDays(summit: summit), selected: $selected, height: 210)
                .animation(.snappy, value: summit)
            HStack {
                Text(summit ? "Summit\(f.summitFt.map { " · \($0.formatted()) ft" } ?? "")" : "Mid-mountain\(f.midFt.map { " · \($0.formatted()) ft" } ?? "")")
                    .font(.footnote.weight(.medium)).foregroundStyle(Brand.label)
                Spacer()
                if f.hasSummit {
                    Picker("Elevation", selection: $summit) {
                        Text("Mid").tag(false)
                        Text("Summit").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 150)
                }
            }
        }
    }

    // The other numbers, quiet, in one glass strip.
    @ViewBuilder private func facts(_ f: ResortForecast) -> some View {
        if typeSize.isAccessibilitySize {
            // Big text: two by two, so nothing gets cut off.
            Grid(horizontalSpacing: 0, verticalSpacing: 16) {
                GridRow {
                    Fact(value: (f.next3DaysIn ?? 0).inches, title: "Next 3 days")
                    Fact(value: (f.next14DaysIn ?? 0).inches, title: "14 days")
                }
                GridRow {
                    Fact(value: (f.last48hIn ?? 0).inches, title: "Last 48 hrs")
                    if let t = f.tempF { Fact(value: "\(t)°", title: "Now", snow: false) }
                }
            }
            .padding(.vertical, 16)
            .glassCard(20)
            .snowPile(f.mood.pileDepth, radius: 20, delay: 0.8)
        } else {
            factStrip(f).snowPile(f.mood.pileDepth, radius: 20, delay: 0.8)
        }
    }

    @ViewBuilder private func factStrip(_ f: ResortForecast) -> some View {
        HStack(spacing: 0) {
            Fact(value: (f.next3DaysIn ?? 0).inches, title: "Next 3 days")
            Divider().frame(height: 30).overlay(.white.opacity(0.12))
            Fact(value: (f.next14DaysIn ?? 0).inches, title: "14 days")
            Divider().frame(height: 30).overlay(.white.opacity(0.12))
            Fact(value: (f.last48hIn ?? 0).inches, title: "Last 48 hrs")
            if let t = f.tempF {
                Divider().frame(height: 30).overlay(.white.opacity(0.12))
                Fact(value: "\(t)°", title: "Now", snow: false)
            }
        }
        .padding(.vertical, 14)
        .glassCard(20)
    }

    // The resort's places-to-stay page, with the storm's dates when there is one, tagged with where the tap came from.
    private func stay(_ f: ResortForecast, from: String) -> URL {
        var parts = URLComponents(url: NativeAPI.page("/resorts/\(f.slug)/stay"), resolvingAgainstBaseURL: false)!
        var q = parts.queryItems ?? []
        q.append(URLQueryItem(name: "utm_campaign", value: from))
        if let s = f.stormStay { q += [URLQueryItem(name: "checkin", value: s.checkin), URLQueryItem(name: "checkout", value: s.checkout)] }
        parts.queryItems = q
        Analytics.capture("stay_tapped", ["resort": f.slug, "from": from, "storm_dates": f.stormStay != nil])
        return parts.url!
    }

    // Our stay page in the app's own web view (the app look, a back button). Its booking links are turned into
    // paid links by Stay22 on the page and open in the in-app browser, so the commission stays.
    private func openStay(_ url: URL) {
        var path = url.path
        if let q = url.query { path += "?" + q }
        AppShell.openWeb(path)
    }

    @ViewBuilder private func actions(_ f: ResortForecast) -> some View {
        VStack(spacing: 10) {
            if let s = f.stormStay {
                StormStayCard(resort: f.name, stay: s) { openStay(stay(f, from: "storm_card")) }
                    .onAppear { Analytics.once("storm_stay_shown", ["resort": f.slug], key: f.slug) }
            }
            if alertOn {
                // On: a clear "done" state, not a button that just looks a little different.
                HStack(spacing: 12) {
                    Image(systemName: "bell.and.waves.left.and.right.fill").font(.title3).foregroundStyle(Brand.ink)
                        .frame(width: 40, height: 40).background(Brand.ice, in: Circle())
                        .symbolEffect(.bounce, value: alertOn)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Powder alerts on").font(.headline).foregroundStyle(.white)
                        Text("We'll tell you when a big storm lines up at \(f.name).").font(.subheadline).foregroundStyle(Brand.label)
                    }
                    Spacer(minLength: 4)
                    Button { toggleAlert(f) } label: {
                        if alertBusy { ProgressView().tint(.white) } else { Text("Turn off").font(.subheadline.weight(.semibold)) }
                    }
                    .foregroundStyle(Brand.label)
                    .disabled(alertBusy)
                    .accessibilityHint("Turns off \(f.name) alerts")
                }
                .padding(14)
                .glassCard(18)
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Brand.ice.opacity(0.5), lineWidth: 1.5))
                .transition(.scale(scale: 0.96).combined(with: .opacity))
            } else {
                Button { toggleAlert(f) } label: {
                    HStack(spacing: 8) {
                        if alertBusy { ProgressView().tint(Brand.ink) }
                        Label("Get \(f.name) powder alerts", systemImage: "bell.badge.fill")
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(alertBusy)
                .accessibilityHint("A notification when a big storm lines up here")
                .transition(.opacity)
            }
            if alertFailed {
                Text("That didn't go through. Check your connection and try again.")
                    .font(.footnote.weight(.semibold)).foregroundStyle(Brand.amber).multilineTextAlignment(.center)
            }
            if alertOn {
                if !emailSaved {
                    EmailSignup(placement: "resort_alert", resortId: f.id,
                                detail: "Get \(f.name) storm alerts by email too, plus the Thursday Powder Report. Unsubscribe anytime.",
                                compact: true)
                        .padding(14)
                        .glassCard(18)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            if alertDenied {
                Button("Notifications are off for SnowWay. Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                .font(.footnote.weight(.semibold)).foregroundStyle(Brand.amber)
            }
            // Most people already know where they're going (Justin 12/20), so a trip here gets its own full-width row:
            // Plan with this resort picked, asking for the dates. Sending just the forecast is the share button at the top.
            VStack(spacing: 10) {
                Button { AppShell.planTrip(at: f.name) } label: {
                    Label("Start a trip here", systemImage: "calendar.badge.plus").font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .glassButton()
                .accessibilityHint("Pick your dates, then get flights, lift tickets and places to stay")
                if f.stormStay == nil { // with a storm, the storm card above is the one way to rooms
                    Button { openStay(stay(f, from: "resort")) } label: {
                        Label("Places to stay", systemImage: "bed.double.fill").font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .glassButton()
                }
            }
        }
    }

    // The next 3 days at mid-mountain, 3 hours at a time, on the resort's own clock.
    @ViewBuilder private func hourly(_ f: ResortForecast) -> some View {
        // 3 days for everyone (24 three-hour blocks); all 14 days with Plus.
        let all = f.hoursAhead
        let plusActive = PlusStore.shared.isActive
        let blocks = plusActive ? all : Array(all.prefix(24))
        if !blocks.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Hour by hour").font(.caption.weight(.bold)).textCase(.uppercase).foregroundStyle(Brand.label)
                    Spacer()
                    Text("Mid-mountain, resort time").font(.caption2).foregroundStyle(Brand.muted)
                }
                .padding(.horizontal, 16)
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: 4) {
                        ForEach(Array(blocks.enumerated()), id: \.element.id) { index, h in
                            let newDay = index == 0 || blocks[index - 1].t.prefix(10) != h.t.prefix(10)
                            HourColumn(hour: h, dayLabel: newDay ? (index == 0 ? "Today" : h.weekday) : nil,
                                       first: index == 0)
                        }
                        if !plusActive && all.count > blocks.count {
                            // The rest of the two weeks, with how much snow is in it, behind one tap.
                            let later = all.dropFirst(blocks.count).reduce(0) { $0 + $1.snowIn }
                            Button { PlusStore.gate("forecast_hourly"); showPlusForecast = true } label: {
                                VStack(spacing: 6) {
                                    Text("PLUS").font(.system(size: 10, weight: .heavy)).foregroundStyle(Brand.ink)
                                        .padding(.horizontal, 6).padding(.vertical, 2).background(Brand.snow, in: Capsule())
                                    Text("\(max(1, Int((Double(all.count - blocks.count) * 3 / 24).rounded()))) more days").font(.footnote.weight(.bold)).foregroundStyle(.white)
                                    if later >= 1 { Text("\(Int(later.rounded()))″ more snow").font(.caption.weight(.semibold)).foregroundStyle(Brand.ice) }
                                    Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(Brand.muted)
                                }
                                .frame(width: 104).frame(maxHeight: .infinity)
                                .padding(.vertical, 10)
                                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("See all 14 days hour by hour with Plus")
                        }
                    }
                    .padding(.horizontal, 12)
                }
                .scrollClipDisabled()
            }
            .padding(.vertical, 14)
            .glassCard(22)
        }
    }

    // The snow report: new snow, snow on the ground at the nearest station, right now, and the resort's own pages.
    @ViewBuilder private func snowReport(_ f: ResortForecast) -> some View {
        if let r = f.report {
            VStack(alignment: .leading, spacing: 12) {
                Text("Snow report").font(.caption.weight(.bold)).textCase(.uppercase).foregroundStyle(Brand.label)
                // Tiles two across; with an odd count the last one spans the row (no empty gap).
                let tiles: [ReportTile] = [
                    ReportTile(value: (r.last24hIn ?? 0).inchesText, title: "New snow, 24 hrs", snow: (r.last24hIn ?? 0) > 0),
                    r.last7DaysIn.map { ReportTile(value: $0.inchesText, title: "Past 7 days", snow: $0 > 0) },
                    r.depthIn.map { ReportTile(value: $0.inches, title: "On the ground", detail: r.depthStation.map { "\($0) station" }) },
                    r.season.map { ReportTile(value: f.status ?? "", title: $0, small: true) },
                    r.windMph.map { ReportTile(value: "\($0) mph", title: "Wind now", detail: r.sky) },
                    f.summitFt.map { ReportTile(value: "\($0.formatted())′", title: "Summit", detail: r.baseFt.map { "Base \($0.formatted())′" }) },
                ].compactMap { $0 }
                let across = typeSize.isAccessibilitySize ? 1 : 2
                VStack(spacing: 10) {
                    ForEach(Array(stride(from: 0, to: tiles.count, by: across)), id: \.self) { i in
                        HStack(alignment: .top, spacing: 10) {
                            ForEach(i..<min(i + across, tiles.count), id: \.self) { j in tiles[j] }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
                let links: [(String, String, () -> Void)] = [
                    // The resort's own pages, straight in the in-app browser (older server answers: our page about them).
                    r.webcamsUrl.flatMap(URL.init(string:)).map { url in ("Webcams", "web.camera", {
                        Analytics.capture("webcams_tapped", ["resort": f.slug]); outside = url }) }
                        ?? r.webcamsPath.map { path in ("Webcams", "web.camera", { AppShell.openWeb(path) }) },
                    r.trailMapUrl.flatMap(URL.init(string:)).map { url in ("Trail map", "map", {
                        Analytics.capture("trail_map_tapped", ["resort": f.slug]); outside = url }) }
                        ?? r.trailMapPath.map { path in ("Trail map", "map", { AppShell.openWeb(path) }) },
                    r.officialUrl.flatMap(URL.init(string:)).map { url in ("Official", "arrow.up.right.square", {
                        Analytics.capture("official_report_tapped", ["resort": f.slug])
                        outside = url
                    }) }
                ].compactMap { $0 }
                if !links.isEmpty {
                    // Icon over the word, so three fit side by side with every word whole.
                    HStack(spacing: 10) {
                        ForEach(links, id: \.0) { title, symbol, go in
                            Button(action: go) {
                                VStack(spacing: 6) {
                                    Image(systemName: symbol).font(.title3)
                                    Text(title).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.85)
                                }
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 12)
                                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(0.12)))
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Text("Modeled at mid-mountain\(f.midFt.map { " (\($0.formatted()) ft)" } ?? "") from Open-Meteo. Snow on the ground is natural snow at one station, not the groomed base. Lifts open and base depth are on the official report.")
                    .font(.caption2).foregroundStyle(Brand.muted)
            }
            .padding(16)
            .glassCard(22)
        }
    }

    // Flights to the resort's airport from your home airport, in the in-app browser. No home airport yet: ask once.
    @ViewBuilder private func gettingThere(_ f: ResortForecast) -> some View {
        if let to = f.airport {
            let from = HomeAirport.find(homeAirport)
            HStack(spacing: 12) {
                Image(systemName: "airplane").font(.title3).foregroundStyle(.white).frame(width: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text(from.map { "\($0.code) to \(to)" } ?? "Fly into \(to)").font(.body.weight(.semibold)).foregroundStyle(.white)
                    Button(from == nil ? "Set your home airport" : "From \(from!.city) · change") { pickingAirport = true }
                        .font(.footnote).foregroundStyle(Brand.label).buttonStyle(.plain)
                }
                Spacer()
                Button("Flights") {
                    Analytics.capture("flights_tapped", ["resort": f.slug, "from": from?.code ?? ""])
                    outside = flights(to: to, from: from?.code, f)
                }
                .font(.subheadline.weight(.semibold))
                .glassButton()
            }
            .padding(16)
            .glassCard(22)
        }
    }

    // The same search the resort page links: storm dates when there is a storm, else 2 to 5 days out.
    private func flights(to: String, from: String?, _ f: ResortForecast) -> URL {
        let day = NativeAPI.dayFormatter
        let depart = f.stormStay?.checkin ?? day.string(from: Calendar.current.date(byAdding: .day, value: 2, to: .now)!)
        let back = f.stormStay?.checkout ?? day.string(from: Calendar.current.date(byAdding: .day, value: 5, to: .now)!)
        let route = from.map { "\($0)-\(to)" } ?? to
        return URL(string: "https://www.kayak.com/flights/\(route)/\(depart)/\(back)?sort=bestflight_a")!
    }

    @ViewBuilder private func dayList(_ f: ResortForecast) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Day by day").font(.caption.weight(.bold)).textCase(.uppercase).foregroundStyle(Brand.label).padding(.bottom, 6)
            ForEach(Array(f.days.prefix(10).enumerated()), id: \.element.id) { index, day in
                let value = summit ? (day.summitIn ?? day.snowIn) : day.snowIn
                let big = typeSize.isAccessibilitySize
                HStack(spacing: 12) {
                    // The feed starts on today at the resort, so the first row is "Today" wherever the phone is.
                    Text(index == 0 ? "Today" : day.day.formatted(.dateTime.weekday(big ? .wide : .abbreviated)))
                        .font(.body.weight(.semibold)).frame(minWidth: big ? nil : 56, alignment: .leading)
                    Image(systemName: Sky.symbol(day.sky, snow: value))
                        .symbolRenderingMode(.multicolor)
                        .font(.title3)
                        .frame(width: 32)
                    Text(value > 0 ? value.inchesText : "–")
                        .font(.snowNumber(20))
                        .foregroundStyle(value > 0 ? Brand.snow : Brand.muted)
                        .frame(minWidth: big ? nil : 56, alignment: .leading)
                    Spacer()
                    if let hi = day.highF, let lo = day.lowF, !big {
                        Text("\(lo)°").foregroundStyle(Brand.muted).monospacedDigit()
                        Text("\(hi)°").foregroundStyle(.white).monospacedDigit()
                    }
                }
                .padding(.vertical, 11)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(index == 0 ? "Today" : day.day.formatted(.dateTime.weekday(.wide))): \(value > 0 ? "\(value.inchesText) of snow" : "no snow"). \(day.sky ?? ""). High \(day.highF ?? 0), low \(day.lowF ?? 0).")
                .accessibilityRotorEntry(id: day.id, in: rotor)
                if index < min(f.days.count, 10) - 1 { Divider().overlay(.white.opacity(0.1)) }
            }
        }
        .padding(16)
        .glassCard(22)
        .snowPile(f.mood.pileDepth * 0.8, radius: 22, delay: 1.4)
        // VoiceOver: the "Snow days" rotor jumps straight between days with snow.
        .accessibilityRotor("Snow days") {
            ForEach(f.days.prefix(10).filter { (summit ? ($0.summitIn ?? $0.snowIn) : $0.snowIn) > 0 }) { day in
                AccessibilityRotorEntry("\(day.day.formatted(.dateTime.weekday(.wide))), \((summit ? (day.summitIn ?? day.snowIn) : day.snowIn).inchesText)", id: day.id, in: rotor)
            }
        }
    }
}

// Three hours: the time, the sky, the temperature, the snow (cyan) and the wind. The first block of each day says which day.
struct HourColumn: View {
    let hour: ResortForecast.Hour
    let dayLabel: String?
    let first: Bool

    var body: some View {
        VStack(spacing: 6) {
            Text(dayLabel ?? " ").font(.caption2.weight(.heavy)).textCase(.uppercase).foregroundStyle(dayLabel == nil ? .clear : .white)
            Text(first ? "Now" : hour.timeLabel).font(.caption.weight(.semibold)).foregroundStyle(Brand.label)
            Image(systemName: Sky.symbol(hour.sky, snow: hour.snowIn * 8)) // 3 hours, so a day's worth of snow reads the same
                .symbolRenderingMode(.multicolor).font(.title3).frame(height: 26)
            Text(hour.tempF.map { "\($0)°" } ?? "–").font(.subheadline.weight(.semibold)).foregroundStyle(.white).monospacedDigit()
            Text(hour.snowIn > 0 ? hour.snowIn.inchesText : (hour.rain ? "rain" : "–"))
                .font(.snowNumber(15, weight: .bold))
                .foregroundStyle(hour.snowIn > 0 ? Brand.snow : Brand.muted)
            Text(hour.windMph.map { "\($0) mph" } ?? "").font(.caption2).foregroundStyle(Brand.muted).lineLimit(1)
        }
        .frame(width: 56)
        .padding(.vertical, 8)
        .background(first ? Color.white.opacity(0.08) : .clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(dayLabel.map { "\($0), " } ?? "")\(first ? "now" : hour.timeLabel): \(hour.tempF.map { "\($0) degrees" } ?? ""), \(hour.snowIn > 0 ? "\(hour.snowIn.inchesText) of snow" : hour.rain ? "rain" : "no snow"), wind \(hour.windMph ?? 0) miles an hour")
    }
}

// One snow report tile: a big value and what it is.
struct ReportTile: View {
    let value: String
    let title: String
    var detail: String?
    var snow = false
    var small = false

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value).font(small ? .title3.weight(.bold) : .snowNumber(26, weight: .bold))
                .foregroundStyle(snow ? Brand.snow : .white).lineLimit(1).minimumScaleFactor(0.6)
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(Brand.label).fixedSize(horizontal: false, vertical: true)
            if let detail { Text(detail).font(.caption2).foregroundStyle(Brand.muted).fixedSize(horizontal: false, vertical: true) }
        }
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .topLeading)
        .padding(12)
        .frame(maxHeight: .infinity, alignment: .top) // same height as its neighbor in the row
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// One quiet number in the facts strip.
struct Fact: View {
    let value: String
    let title: String
    var snow = true

    var body: some View {
        VStack(spacing: 2) {
            Text(value).font(.snowNumber(20, weight: .bold)).foregroundStyle(snow && value != "0″" ? Brand.snow : .white)
            Text(title).font(.caption2.weight(.semibold)).foregroundStyle(Brand.label).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

extension URL: @retroactive Identifiable { public var id: String { absoluteString } }

// Places to stay open in an in-app Safari sheet: the app user stays in the app.
struct SafariSheet: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        let vc = SFSafariViewController(url: url)
        vc.preferredControlTintColor = UIColor(Brand.snow)
        vc.preferredBarTintColor = UIColor(Brand.ink)
        return vc
    }
    func updateUIViewController(_ vc: SFSafariViewController, context: Context) {}
}

// Gear for this week at a resort, matched to the forecast. Each item opens the shop in the in-app browser (the
// affiliate link still counts); the guide opens in the app. The disclosure is always on screen.
struct GearSheet: View {
    let resort: String
    let slug: String
    let gear: ResortForecast.Gear
    @Environment(\.dismiss) private var dismiss
    @State private var shop: URL?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(gear.note).font(.subheadline).foregroundStyle(Brand.label)
                    ForEach(gear.sets, id: \.title) { set in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(set.title).font(.headline).foregroundStyle(.white)
                            VStack(spacing: 0) {
                                ForEach(Array(set.items.enumerated()), id: \.element.label) { i, item in
                                    Button {
                                        Analytics.capture("gear_tapped", ["resort": slug, "item": item.label, "from": "gear_sheet"])
                                        shop = URL(string: item.url)
                                    } label: {
                                        HStack {
                                            Text(item.label.prefix(1).uppercased() + item.label.dropFirst()).foregroundStyle(.white)
                                            Spacer()
                                            Image(systemName: "arrow.up.right").font(.footnote.weight(.semibold)).foregroundStyle(Brand.muted)
                                        }
                                        .padding(.horizontal, 16).padding(.vertical, 13)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    if i < set.items.count - 1 { Divider().overlay(.white.opacity(0.1)).padding(.leading, 16) }
                                }
                            }
                            .glassCard(18)
                            if let guide = set.guide {
                                Button {
                                    dismiss()
                                    AppShell.openWeb(guide.path)
                                } label: {
                                    Label(guide.label, systemImage: "book").font(.subheadline.weight(.semibold))
                                }
                                .tint(Brand.snow)
                            }
                        }
                    }
                    Text("Shopping links may earn SnowWay a commission.").font(.caption).foregroundStyle(Brand.muted)
                }
                .padding()
                .readableColumn(560)
            }
            .background(Brand.ink)
            .navigationTitle("Gear for \(resort)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .sheet(item: $shop) { url in SafariSheet(url: url).ignoresSafeArea() }
        }
        .tint(.white)
        .preferredColorScheme(.dark)
        .presentationDetents([.medium, .large])
        .onAppear { Analytics.screen("gear", ["resort": slug]) }
    }
}
