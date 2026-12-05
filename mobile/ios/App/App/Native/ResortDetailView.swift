import Charts
import SafariServices
import SwiftUI

// One resort's forecast, native: the week's total up top, 14 days of snow as a chart, then day by day.
struct ResortDetailView: View {
    let slug: String
    @State private var forecast: ResortForecast?
    @State private var failed = false
    @State private var summit = false
    @State private var stayURL: URL?
    @State private var alertOn = false
    @State private var alertBusy = false
    @State private var alertDenied = false
    @State private var shown = 0 // the big number counts up from 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            if let f = forecast {
                VStack(alignment: .leading, spacing: 22) {
                    header(f)
                    stats(f)
                    chart(f)
                    actions(f)
                    dayList(f)
                    Button { AppShell.openWeb("/resorts/\(f.slug)") } label: {
                        Label("Hourly forecast, snow report and trip planning", systemImage: "safari")
                            .font(.subheadline.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    UpdatedLine(date: NativeAPI.parseStamp(f.updatedAt)).frame(maxWidth: .infinity)
                }
                .padding()
            } else if failed {
                ContentUnavailableView {
                    Label("No connection", systemImage: "wifi.slash")
                } description: {
                    Text("This forecast couldn't load.")
                } actions: {
                    Button("Try again") { Task { await load() } }.buttonStyle(.borderedProminent)
                }
                .padding(.top, 60)
            } else {
                ProgressView().controlSize(.large).padding(.top, 120)
            }
        }
        .background(Brand.ink)
        .navigationTitle(forecast?.name ?? "")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if let f = forecast {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: NativeAPI.shareURL("/resorts/\(f.slug)"),
                              message: Text(shareLine(f))) { Image(systemName: "square.and.arrow.up") }
                        .accessibilityLabel("Share \(f.name)'s forecast")
                }
            }
        }
        .refreshable { await load() }
        .task { await load() }
        .task { await loadAlert() }
        .sensoryFeedback(.success, trigger: alertOn) { _, on in on }
        .sheet(item: $stayURL) { url in SafariSheet(url: url).ignoresSafeArea() }
        .sensoryFeedback(.selection, trigger: summit)
    }

    private func load() async {
        do {
            let f = try await NativeAPI.forecast(slug)
            forecast = f
            failed = false
            let target = f.next7DaysIn ?? 0
            if reduceMotion || shown == target { shown = target } else {
                shown = 0
                withAnimation(.snappy(duration: 0.9)) { shown = target }
            }
        } catch {
            if forecast == nil { failed = true }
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
                if await NativeAlerts.disable(resortId: id) { alertOn = false }
            } else if await NativeAlerts.enable(resortId: id) {
                alertOn = true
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
            Text(f.region).foregroundStyle(Brand.muted)
            ForEach(f.passes, id: \.self) { pass in
                Text(pass).font(.caption.weight(.bold)).padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Brand.card, in: Capsule()).overlay(Capsule().strokeBorder(Brand.line))
            }
            if let status = f.status {
                Text(status).font(.caption.weight(.bold)).foregroundStyle(status == "Open" ? Color.green : Brand.amber)
            }
        }
        .font(.subheadline)
    }

    @ViewBuilder private func stats(_ f: ResortForecast) -> some View {
        let week = f.next7DaysIn ?? 0
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(shown.inches)
                    .font(.snowNumber(80))
                    .foregroundStyle(LinearGradient(colors: [Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                    .contentTransition(.numericText(value: Double(shown)))
                VStack(alignment: .leading, spacing: 2) {
                    Text("next 7 days").font(.headline).foregroundStyle(.white)
                    Text(verdict(week)).font(.subheadline).foregroundStyle(Brand.amber)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(week) inches of snow in the next 7 days. \(verdict(week))")
            HStack(spacing: 10) {
                StatTile(title: "Next 3 days", value: (f.next3DaysIn ?? 0).inches)
                StatTile(title: "14 days", value: (f.next14DaysIn ?? 0).inches)
                StatTile(title: "Last 48 hrs", value: (f.last48hIn ?? 0).inches, tint: Brand.amber)
                if let t = f.tempF { StatTile(title: "Now", value: "\(t)°") }
            }
        }
    }

    private func verdict(_ inches: Int) -> String {
        switch inches {
        case 24...: "Call in sick?"
        case 12..<24: "Powder day incoming"
        case 6..<12: "Fresh snow on the way"
        case 1..<6: "A little fresh snow"
        default: "Bluebird week ahead"
        }
    }

    @ViewBuilder private func chart(_ f: ResortForecast) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Snow by day").font(.title3.weight(.bold))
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
            Chart(f.days) { day in
                let value = summit ? (day.summitIn ?? day.snowIn) : day.snowIn
                BarMark(x: .value("Day", day.day, unit: .day), y: .value("Inches", value))
                    .foregroundStyle(LinearGradient(colors: [Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                    .cornerRadius(4)
                    .accessibilityLabel(day.day.formatted(.dateTime.weekday(.wide).month().day()))
                    .accessibilityValue(value.inchesText)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 2)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated)).foregroundStyle(Brand.muted)
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine().foregroundStyle(Brand.line)
                    AxisValueLabel { if let v = value.as(Double.self) { Text("\(Int(v))″").foregroundStyle(Brand.muted) } }
                }
            }
            .frame(height: 180)
            .animation(.snappy, value: summit)
            Text(summit ? "Summit forecast\(f.summitFt.map { " at \($0.formatted()) ft" } ?? "")" : "Mid-mountain forecast\(f.midFt.map { " at \($0.formatted()) ft" } ?? "")")
                .font(.footnote).foregroundStyle(Brand.muted)
        }
        .padding(16)
        .background(Brand.card.opacity(0.5), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    @ViewBuilder private func actions(_ f: ResortForecast) -> some View {
        VStack(spacing: 10) {
            Button { toggleAlert(f) } label: {
                HStack {
                    if alertBusy { ProgressView().tint(alertOn ? .white : Brand.ink) }
                    Label(alertOn ? "\(f.name) alerts are on" : "Get \(f.name) powder alerts",
                          systemImage: alertOn ? "bell.fill" : "bell.badge.fill")
                        .contentTransition(.symbolEffect(.replace))
                }
                .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(alertOn ? Brand.card : Brand.snow)
            .foregroundStyle(alertOn ? .white : Brand.ink)
            .disabled(alertBusy)
            .accessibilityHint(alertOn ? "Turns off \(f.name) alerts" : "A notification when a big storm lines up here")
            if alertOn {
                Text("We'll notify you when \(f.name) has a big storm in the forecast. Tap again to turn off.")
                    .font(.footnote).foregroundStyle(Brand.muted).multilineTextAlignment(.center)
            }
            if alertDenied {
                Button("Notifications are off for SnowWay. Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                .font(.footnote.weight(.semibold)).foregroundStyle(Brand.amber)
            }
            HStack(spacing: 10) {
                Button { stayURL = NativeAPI.page("/resorts/\(f.slug)/stay") } label: {
                    Label("Places to stay", systemImage: "bed.double.fill").frame(maxWidth: .infinity).padding(.vertical, 4)
                }
                ShareLink(item: NativeAPI.shareURL("/resorts/\(f.slug)"), message: Text(shareLine(f))) {
                    Label("Send to crew", systemImage: "person.2.fill").frame(maxWidth: .infinity).padding(.vertical, 4)
                }
            }
            .buttonStyle(.bordered)
            .tint(.white)
        }
    }

    @ViewBuilder private func dayList(_ f: ResortForecast) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Day by day").font(.title3.weight(.bold)).padding(.bottom, 8)
            ForEach(f.days.prefix(10)) { day in
                let value = summit ? (day.summitIn ?? day.snowIn) : day.snowIn
                HStack(spacing: 12) {
                    Text(Calendar.current.isDateInToday(day.day) ? "Today" : day.day.formatted(.dateTime.weekday(.abbreviated)))
                        .font(.body.weight(.semibold)).frame(width: 56, alignment: .leading)
                    Image(systemName: Sky.symbol(day.sky, snow: value))
                        .symbolRenderingMode(.multicolor)
                        .font(.title3)
                        .frame(width: 32)
                    Text(value > 0 ? value.inchesText : "–")
                        .font(.snowNumber(20))
                        .foregroundStyle(value > 0 ? Brand.snow : Brand.muted)
                        .frame(width: 56, alignment: .leading)
                    Spacer()
                    if let hi = day.highF, let lo = day.lowF {
                        Text("\(lo)°").foregroundStyle(Brand.muted).monospacedDigit()
                        Text("\(hi)°").foregroundStyle(.white).monospacedDigit()
                    }
                }
                .padding(.vertical, 10)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(day.day.formatted(.dateTime.weekday(.wide))): \(value > 0 ? "\(value.inchesText) of snow" : "no snow"). \(day.sky ?? ""). High \(day.highF ?? 0), low \(day.lowF ?? 0).")
                Divider().overlay(Brand.line)
            }
        }
    }
}

struct StatTile: View {
    let title: String
    let value: String
    var tint: Color = .white

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.snowNumber(22)).foregroundStyle(tint)
            Text(title).font(.caption2.weight(.semibold)).foregroundStyle(Brand.muted).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Brand.card.opacity(0.5), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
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
