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
    @State private var alertOn = false
    @State private var alertBusy = false
    @State private var alertDenied = false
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
                            dayList(f)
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
                        dayList(f)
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
            if env["SNOWWAY_SCROLL"] == "actions" { try? await Task.sleep(for: .seconds(1)); proxy.scrollTo("actions", anchor: .top) }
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
        .sensoryFeedback(.selection, trigger: summit)
        .onChange(of: selected) { _, day in
            guard day != nil, !scrubbed, let f = forecast else { return }
            scrubbed = true
            Analytics.capture("chart_scrubbed", ["resort": f.slug, "screen": "resort"])
        }
    }

    @ViewBuilder private func footer(_ f: ResortForecast) -> some View {
        Button { AppShell.openWeb("/resorts/\(f.slug)") } label: {
            Label("Hourly forecast, snow report and trip planning", systemImage: "safari")
                .font(.subheadline.weight(.semibold))
        }
        .tint(.white)
        .frame(maxWidth: .infinity)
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
        guard NativeAlerts.token != nil else { return }
        let alerts = await NativeAlerts.current()
        var id = forecast?.id
        if id == nil { id = (try? await NativeAPI.forecast(slug))?.id }
        if let id { alertOn = alerts.contains { $0.resortId == id } }
    }

    private func toggleAlert(_ f: ResortForecast) {
        guard let id = f.id else { return }
        alertBusy = true
        Task {
            if alertOn {
                if await NativeAlerts.turnOff(.init(resortId: id, crewToken: nil, thresholdInches: nil, label: "")) { alertOn = false } // the website's switch follows
            } else if await NativeAlerts.enable(resortId: id) {
                alertOn = true
                Analytics.capture("alert_turned_on", ["resort": f.slug, "from": "resort"])
            } else {
                alertDenied = await NativeAlerts.permission() == .denied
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
            Button { toggleAlert(f) } label: {
                HStack(spacing: 8) {
                    if alertBusy { ProgressView().tint(alertOn ? .white : Brand.ink) }
                    Label(alertOn ? "\(f.name) alerts are on" : "Get \(f.name) powder alerts",
                          systemImage: alertOn ? "bell.fill" : "bell.badge.fill")
                        .contentTransition(.symbolEffect(.replace))
                }
            }
            .buttonStyle(PrimaryButtonStyle(filled: !alertOn))
            .disabled(alertBusy)
            .accessibilityHint(alertOn ? "Turns off \(f.name) alerts" : "A notification when a big storm lines up here")
            if alertOn {
                Text("We'll notify you when \(f.name) has a big storm in the forecast. Tap again to turn off.")
                    .font(.footnote).foregroundStyle(Brand.muted).multilineTextAlignment(.center)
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
            (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))) {
                Button { openStay(stay(f, from: "resort")) } label: {
                    Label("Places to stay", systemImage: "bed.double.fill").font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .glassButton()
                ShareLink(item: NativeAPI.shareURL("/resorts/\(f.slug)"), message: Text(shareLine(f))) {
                    Label("Send to crew", systemImage: "person.2.fill").font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .glassButton()
            }
        }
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
