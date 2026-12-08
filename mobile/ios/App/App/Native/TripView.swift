import SwiftUI
import WebKit

// One trip, native: the snow for your dates and the countdown, who's in, I'm in / Maybe (big until you answer, then
// one line), the next step (get the crew in, or book a place for everyone), places to stay and flights through our
// stay page (so the bookings earn), and add to calendar.
struct TripPage: Codable {
    struct Resort: Codable { let slug: String; let name: String; let airport: String? }
    struct Crew: Codable { let token: String; let name: String }
    struct Option: Codable, Hashable { let key: String; let label: String }

    let token: String
    let title: String
    let url: String
    let shareUrl: String
    let shareText: String
    let resort: Resort
    let crew: Crew
    let dates: String
    let countdown: String
    let over: Bool
    let adults: Int
    let forecast: Bool
    let forecastInches: Int?
    let oddsPercent: Int?
    let oddsMonth: String?
    let forecastFrom: String
    let meId: Int?
    let status: String?
    let creator: Bool
    let statuses: [Option]
    let going: [String]
    var goingMe: Bool?
    var goingOthers: [String]?
    var goingUnnamed: Int?
    let waiting: [String]
    let stayPath: String
    let calendarUrl: String
    struct Recap: Codable {
        struct Row: Codable, Hashable { let name: String; let me: Bool; let days: Int; let verticalM: Double; let runs: Int; let topSpeedMs: Double
            enum CodingKeys: String, CodingKey { case name, me, days, runs; case verticalM = "vertical_m", topSpeedMs = "top_speed_ms" } }
        let title: String
        let rows: [Row]
        let totalVerticalM: Double
        enum CodingKeys: String, CodingKey { case title, rows; case totalVerticalM = "total_vertical_m" }
    }
    var recap: Recap? // once the trip starts: what everyone skied in its dates

    enum CodingKeys: String, CodingKey {
        case token, title, url, resort, crew, dates, countdown, over, adults, forecast, status, creator, statuses, going, waiting
        case shareUrl = "share_url", shareText = "share_text", forecastInches = "forecast_inches", oddsPercent = "odds_percent"
        case goingMe = "going_me", goingOthers = "going_others", goingUnnamed = "going_unnamed"
        case oddsMonth = "odds_month", forecastFrom = "forecast_from", meId = "me_id", stayPath = "stay_path", calendarUrl = "calendar_url"
        case recap
    }
}

@MainActor @Observable
final class TripStore {
    let token: String
    var page: TripPage?
    var failed = false
    var gone = false // cancelled, or the link is wrong
    var cancelling = false
    var answeringNow = false
    private var saveName: String { "trip-\(token)" }

    init(token: String) {
        self.token = token
        page = SavedCopy.read(TripPage.self, saveName)
    }

    func load() async {
        var request = URLRequest(url: url("/trip/\(token)"), cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        await CrewPageStore.addCrewCookies(to: &request)
        let result = try? await NativeAPI.session.data(for: request)
        let status = (result?.1 as? HTTPURLResponse)?.statusCode
        if status == 404 || status == 410 { // not a connection problem: the trip isn't there any more
            page = nil; gone = true; failed = false
            SavedCopy.remove(saveName)
            return
        }
        guard status == 200, let data = result?.0, let p = try? JSONDecoder().decode(TripPage.self, from: data) else {
            if page == nil { failed = true }
            return
        }
        page = p
        failed = false
        SavedCopy.write(data, as: saveName)
    }

    func answer(_ status: String) async {
        guard !answeringNow else { return }
        answeringNow = true
        defer { answeringNow = false }
        let reply = await send("POST", "/trip/\(token)/rsvp", body: "status=\(status)")
        Analytics.capture("trip_rsvp", ["answer": status, "from": "native"])
        // New to the crew: the phone remembers you (the web view keeps the crew), then the page shows your answer.
        if let data = reply, let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let claim = json["claim_path"] as? String {
            AppShell.rememberCrew(claimPath: claim)
            // Wait (up to 8 seconds) until the web view has the crew cookie, so the page knows it's you.
            let name = "crew_\(page?.crew.token ?? "")"
            for _ in 0..<16 {
                try? await Task.sleep(for: .milliseconds(500))
                if await WKWebsiteDataStore.default().httpCookieStore.allCookies().contains(where: { $0.name == name }) { break }
            }
        }
        await load()
    }

    func cancel() async -> Bool {
        guard !cancelling else { return false }
        cancelling = true
        defer { cancelling = false }
        let ok = await send("DELETE", "/trip/\(token)", body: nil) != nil
        if ok {
            Analytics.capture("trip_cancelled", ["from": "native"])
            SavedCopy.remove(saveName)
            NotificationCenter.default.post(name: .snowWayTripsChanged, object: token)
        }
        return ok
    }

    private func send(_ method: String, _ path: String, body: String?) async -> Data? {
        var request = URLRequest(url: url(path), timeoutInterval: 15)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("1", forHTTPHeaderField: "X-SnowWay-Native")
        if let body {
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            request.httpBody = body.data(using: .utf8)
        }
        await CrewPageStore.addCrewCookies(to: &request)
        return try? await NativeAPI.fetch(request)
    }

    private func url(_ path: String) -> URL {
        var parts = URLComponents(url: NativeAPI.base, resolvingAgainstBaseURL: false)!
        parts.path = path
        return parts.url!
    }
}

struct TripView: View {
    @State private var store: TripStore
    @State private var changing = false
    @State private var answering: String?
    @State private var copied = false
    @State private var confirmCancel = false
    @State private var calendar: URL?
    @State private var cancelFailed = false

    init(token: String) { _store = State(initialValue: TripStore(token: token)) }

    var body: some View {
        ScrollView {
            if let p = store.page {
                VStack(alignment: .leading, spacing: 20) {
                    hero(p)
                    if let r = p.recap { recap(p, r) }
                    whosIn(p)
                    if p.status == nil || changing { ask(p) }
                    nextStep(p)
                    if p.status != nil && !changing { answeredLine(p) }
                    stay(p)
                    links(p)
                }
                .padding()
                .padding(.bottom, 24)
                .readableColumn()
            } else if store.gone {
                VStack(spacing: 14) {
                    Image(systemName: "calendar.badge.minus").font(.system(size: 44)).foregroundStyle(Brand.label)
                    Text("This trip was cancelled").font(.title2.weight(.bold))
                    Text("The crew is still there. Plan a new trip any time.").foregroundStyle(Brand.label).multilineTextAlignment(.center)
                    Button("Back") { AppShell.pop() }.buttonStyle(PrimaryButtonStyle(compact: true))
                }
                .padding(.top, 80).padding(.horizontal)
            } else if store.failed {
                WaitingForConnection(what: "this trip", rows: 4) { await store.load() }.padding(.top, 20)
            } else {
                VStack(spacing: 16) { LoadingBlock(height: 220, radius: 26); LoadingRows(count: 3) }.padding()
            }
        }
        .background { SkyBackground(mood: mood, height: 480).ignoresSafeArea() }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .refreshable { await store.load() }
        .task { await store.load() }
        .onAppear { Analytics.screen("trip") }
        .sheet(item: $calendar) { url in SafariSheet(url: url).ignoresSafeArea() }
        .confirmationDialog("Cancel this trip?", isPresented: $confirmCancel, titleVisibility: .visible) {
            Button("Cancel the trip", role: .destructive) {
                Task { if await store.cancel() { AppShell.pop() } else { cancelFailed = true } }
            }
        } message: { Text("The crew stays. Everyone in the crew can still see the snow.") }
        .alert("That didn't go through", isPresented: $cancelFailed) { Button("OK", role: .cancel) {} } message: {
            Text("The trip is still on. Check your connection and try again.")
        }
        .sensoryFeedback(.success, trigger: copied) { _, now in now }
        .animation(.snappy, value: store.page?.status)
        .animation(.snappy, value: changing)
        .tint(.white)
        .preferredColorScheme(.dark)
    }

    // The trip's leaderboard: each person's vertical, days, runs and top speed in the trip dates, and one tap to the chat.
    private func recap(_ p: TripPage, _ r: TripPage.Recap) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(r.title).font(.title3.weight(.bold))
                Spacer()
                Text("\(Units.vertical(r.totalVerticalM)) together").font(.subheadline.weight(.semibold)).foregroundStyle(Brand.snow)
            }
            VStack(spacing: 0) {
                ForEach(Array(r.rows.enumerated()), id: \.offset) { i, row in
                    HStack(spacing: 12) {
                        Text("\(i + 1)").font(.snowNumber(15, weight: .bold)).foregroundStyle(i == 0 ? Brand.snow : Brand.muted).frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.me ? "\(row.name) (you)" : row.name).font(.body.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                            Text("\(row.days) \(row.days == 1 ? "day" : "days") · \(row.runs) runs · \(Units.speed(row.topSpeedMs)) top").font(.caption).foregroundStyle(Brand.label)
                        }
                        Spacer()
                        Text(Units.vertical(row.verticalM)).font(.snowNumber(17, weight: .bold)).foregroundStyle(.white)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 11)
                    .accessibilityElement(children: .combine)
                    if i < r.rows.count - 1 { Divider().overlay(.white.opacity(0.08)).padding(.leading, 50) }
                }
            }
            .glassCard(20)
            // The picture travels in the group chat; the line carries the trip link, which brings friends back.
            if let picture = TripShareCard.render(p, r) {
                ShareLink(item: Image(uiImage: picture), message: Text("\(recapLine(p, r)) \(p.shareUrl)"),
                          preview: SharePreview("\(p.resort.name) trip", image: Image(uiImage: picture))) {
                    Label("Send to the group chat", systemImage: "message.fill")
                }
                .buttonStyle(PrimaryButtonStyle())
                .simultaneousGesture(TapGesture().onEnded { Analytics.capture("trip_recap_shared", ["people": r.rows.count, "picture": true]) })
            } else {
                ShareLink(item: URL(string: p.url) ?? URL(string: "https://snowway.app")!, message: Text(recapLine(p, r))) {
                    Label("Send to the group chat", systemImage: "message.fill")
                }
                .buttonStyle(PrimaryButtonStyle())
                .simultaneousGesture(TapGesture().onEnded { Analytics.capture("trip_recap_shared", ["people": r.rows.count]) })
            }
        }
    }

    // "Vail, Jan 15 to 18: 3 of us skied 41,200 ft. Sam led with 16,400 ft." In this phone's units.
    private func recapLine(_ p: TripPage, _ r: TripPage.Recap) -> String {
        let who = r.rows.count == 1 ? "1 of us" : "\(r.rows.count) of us"
        let lead = r.rows.first.map { " \($0.name) led with \(Units.vertical($0.verticalM))." } ?? ""
        return "\(p.resort.name), \(p.dates): \(who) skied \(Units.vertical(r.totalVerticalM)) of vertical.\(r.rows.count > 1 ? lead : "")"
    }

    private var mood: SkyMood {
        guard let p = store.page else { return .cloudy }
        let inches = p.forecastInches ?? 0
        return inches >= 12 ? .storm : inches > 0 ? .snowing : (p.forecast ? .bluebird : .snowing)
    }

    // The snow for your dates and how long until you go.
    private func hero(_ p: TripPage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(p.resort.name) · \(p.dates)".uppercased()).font(.caption.weight(.heavy)).tracking(1.2).foregroundStyle(Brand.label)
                    .lineLimit(1).minimumScaleFactor(0.8)
                Spacer()
                Text(p.countdown).font(.caption.weight(.heavy)).padding(.horizontal, 10).padding(.vertical, 5)
                    .background(.white, in: Capsule()).foregroundStyle(Brand.ink)
            }
            Text(p.crew.name).font(.largeTitle.weight(.heavy)).lineLimit(2).minimumScaleFactor(0.7)
            HStack(alignment: .lastTextBaseline, spacing: 8) {
                if p.forecast, let inches = p.forecastInches, inches > 0 {
                    bigNumber("\(inches)″")
                    Text("forecast for your dates").font(.subheadline.weight(.semibold)).foregroundStyle(Brand.label)
                } else if p.forecast {
                    Text("No new snow in the forecast yet").font(.title3.weight(.bold))
                } else if let pct = p.oddsPercent, let month = p.oddsMonth {
                    bigNumber("\(pct)%")
                    Text("of \(month) days get a powder day").font(.subheadline.weight(.semibold)).foregroundStyle(Brand.label)
                }
            }
            if !p.forecast, let from = NativeAPI.dayFormatter.date(from: p.forecastFrom) {
                Text("The live forecast for your dates starts \(from.formatted(.dateTime.month(.abbreviated).day())).")
                    .font(.footnote).foregroundStyle(Brand.label)
            }
        }
        .padding(20)
        .glassCard(26)
    }

    private func bigNumber(_ text: String) -> some View {
        Text(text).font(.snowNumber(56))
            .foregroundStyle(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
            .shadow(color: Brand.snow.opacity(0.35), radius: 16, y: 4)
    }

    private func whosIn(_ p: TripPage) -> some View {
        HStack(spacing: 12) {
            HStack(spacing: -8) {
                if p.goingMe == true {
                    Image(systemName: "person.fill").font(.headline).foregroundStyle(Brand.ink)
                        .frame(width: 38, height: 38).background(.white, in: Circle())
                        .overlay(Circle().strokeBorder(Brand.ink, lineWidth: 3))
                }
                ForEach(0..<min(p.goingUnnamed ?? 0, 3), id: \.self) { _ in
                    Image(systemName: "person.fill").font(.subheadline).foregroundStyle(Brand.ink)
                        .frame(width: 38, height: 38).background(Brand.ice, in: Circle())
                        .overlay(Circle().strokeBorder(Brand.ink, lineWidth: 3))
                }
                ForEach(Array(others(p).prefix(5).enumerated()), id: \.offset) { _, name in
                    Text(String(name.prefix(1)).uppercased()).font(.headline.weight(.heavy)).foregroundStyle(Brand.ink)
                        .frame(width: 38, height: 38).background(Brand.ice, in: Circle())
                        .overlay(Circle().strokeBorder(Brand.ink, lineWidth: 3))
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(goingLine(p)).font(.headline)
                if !p.waiting.isEmpty {
                    Text("Waiting on \(p.waiting.formatted(.list(type: .and)))").font(.subheadline).foregroundStyle(Brand.label)
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    // Who's in, without you (older servers send only the full list).
    private func others(_ p: TripPage) -> [String] { p.goingOthers ?? p.going }

    // "Just you so far", "You and Sam are in", "Sam and 1 more are in", "1 person is in", "Nobody's in yet".
    private func goingLine(_ p: TripPage) -> String {
        var names = others(p)
        let unnamed = p.goingUnnamed ?? 0
        if unnamed > 0 { names.append(names.isEmpty && p.goingMe != true ? "\(unnamed) \(unnamed == 1 ? "person" : "people")" : "\(unnamed) more") }
        if p.goingMe == true {
            return names.isEmpty ? "Just you so far" : "You and \(names.formatted(.list(type: .and))) are in"
        }
        if names.isEmpty { return "Nobody's in yet" }
        let solo = names.count == 1 && !(unnamed > 1 && others(p).isEmpty)
        return "\(names.formatted(.list(type: .and))) \(solo ? "is" : "are") in"
    }

    // Not answered (or changing): the question, big.
    private func ask(_ p: TripPage) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Coming on this trip?").font(.title3.weight(.bold))
            HStack(spacing: 8) {
                ForEach(p.statuses, id: \.key) { o in
                    Button {
                        guard answering == nil else { return }
                        answering = o.key
                        Task { await store.answer(o.key); answering = nil; changing = false }
                    } label: {
                        HStack(spacing: 6) {
                            if answering == o.key { ProgressView().controlSize(.mini).tint(o.key == "in" ? Brand.ink : .white) }
                            Text(o.label).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .foregroundStyle(o.key == "in" ? Brand.ink : .white)
                        .background(o.key == "in" ? Color.white : Color.white.opacity(0.1), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(answering != nil)
                }
            }
            .sensoryFeedback(.selection, trigger: answering)
        }
        .padding(18)
        .glassCard(22)
    }

    private func answeredLine(_ p: TripPage) -> some View {
        let label = p.statuses.first { $0.key == p.status }?.label ?? ""
        return HStack {
            Image(systemName: p.status == "in" ? "checkmark.circle.fill" : p.status == "maybe" ? "questionmark.circle.fill" : "xmark.circle.fill")
            Text("You said: \(label)").font(.subheadline.weight(.semibold))
            Spacer()
            Button("Change") { changing = true }.font(.subheadline.weight(.semibold)).foregroundStyle(Brand.label)
        }
        .padding(14)
        .glassCard(18)
    }

    // The one thing to do next: get the crew in, or book a place for everyone.
    @ViewBuilder private func nextStep(_ p: TripPage) -> some View {
        VStack(spacing: 10) {
            if !p.waiting.isEmpty || p.going.count < 2 {
                ShareLink(item: URL(string: p.shareUrl) ?? URL(string: "https://snowway.app/trip/\(p.token)")!, message: Text(p.shareText)) {
                    Label(p.waiting.isEmpty ? "Invite the crew" : "Get \(p.waiting.prefix(2).formatted(.list(type: .and))) in", systemImage: "message.fill")
                }
                .buttonStyle(PrimaryButtonStyle())
                .simultaneousGesture(TapGesture().onEnded { Analytics.capture("trip_share_tapped", ["from": "trip"]) })
            } else {
                Button { openStay(p) } label: { Label("Book a place for \(p.adults)", systemImage: "bed.double.fill") }
                    .buttonStyle(PrimaryButtonStyle())
            }
            Button {
                UIPasteboard.general.string = p.shareUrl
                copied = true
                Task { try? await Task.sleep(for: .seconds(2)); copied = false }
            } label: {
                Label(copied ? "Copied" : "Copy trip link", systemImage: copied ? "checkmark" : "link")
                    .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .glassButton()
        }
    }

    // Lodging and flights for the dates and group size, on our stay page (Stay22 turns those into paid links there).
    private func stay(_ p: TripPage) -> some View {
        Button { openStay(p) } label: {
            HStack(spacing: 14) {
                Image(systemName: "bed.double.fill").font(.title3).foregroundStyle(Brand.ink)
                    .frame(width: 44, height: 44).background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Places to stay\(p.resort.airport != nil ? " and flights" : "")").font(.subheadline.weight(.bold)).foregroundStyle(.white)
                    Text("\(p.dates) · for \(p.adults)").font(.subheadline).foregroundStyle(Brand.label)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(Brand.label)
            }
            .padding(14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .glassCard(20)
    }

    private func links(_ p: TripPage) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                Button { calendar = URL(string: p.calendarUrl) } label: {
                    Label("Add to calendar", systemImage: "calendar.badge.plus").font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .glassButton()
                Button { AppShell.push(ResortDetailView(slug: p.resort.slug)) } label: {
                    Label("Forecast", systemImage: "snowflake").font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .glassButton()
            }
            Button { AppShell.openCrew(p.crew.token) } label: { Label("\(p.crew.name) crew", systemImage: "person.3.fill") }
                .font(.subheadline.weight(.semibold)).foregroundStyle(Brand.label)
            if p.creator {
                Button(store.cancelling ? "Cancelling..." : "Cancel this trip") { confirmCancel = true }.disabled(store.cancelling)
                    .font(.footnote.weight(.semibold)).foregroundStyle(Brand.muted)
            }
        }
        .padding(.top, 4)
    }

    private func openStay(_ p: TripPage) {
        Analytics.capture("stay_tapped", ["resort": p.resort.slug, "from": "trip", "storm_dates": false])
        AppShell.openWeb(p.stayPath)
    }
}


// The trip recap picture for the group chat: story size, the resort and dates, everyone's vertical together, and the
// leaderboard. Same look as the ski day picture.
struct TripShareCard: View {
    let page: TripPage
    let recap: TripPage.Recap
    static let size = CGSize(width: 360, height: 640) // points; rendered at 3x

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image("IconCyan").resizable().frame(width: 26, height: 26).clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                Text("SNOWWAY").font(.system(size: 13, weight: .heavy)).tracking(2).foregroundStyle(.white)
                Spacer()
                Text(page.crew.name).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.6)).lineLimit(1)
            }
            Text(page.resort.name).font(.system(size: 34, weight: .heavy)).foregroundStyle(.white)
                .lineLimit(2).minimumScaleFactor(0.6).padding(.top, 26)
            Text(page.dates).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white.opacity(0.65)).padding(.top, 2)
            Spacer(minLength: 20)
            Text(Units.verticalNumber(recap.totalVerticalM)).font(.system(size: 72, weight: .heavy, design: .rounded)).monospacedDigit()
                .foregroundStyle(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                .shadow(color: Brand.snow.opacity(0.45), radius: 14, y: 3)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text("\(Units.verticalUnit) of vertical together").font(.system(size: 17, weight: .bold)).foregroundStyle(.white.opacity(0.7))
            VStack(spacing: 0) {
                ForEach(Array(recap.rows.prefix(5).enumerated()), id: \.offset) { i, row in
                    HStack(spacing: 10) {
                        Text("\(i + 1)").font(.system(size: 15, weight: .heavy, design: .rounded)).foregroundStyle(i == 0 ? Brand.snow : .white.opacity(0.5)).frame(width: 20)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(row.name.components(separatedBy: " ").first ?? row.name).font(.system(size: 16, weight: .bold)).foregroundStyle(.white).lineLimit(1)
                            Text("\(row.days) \(row.days == 1 ? "day" : "days") · \(row.runs) runs").font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.6))
                        }
                        Spacer()
                        Text(Units.vertical(row.verticalM)).font(.system(size: 16, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(.white)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    if i < min(recap.rows.count, 5) - 1 { Rectangle().fill(.white.opacity(0.08)).frame(height: 1).padding(.leading, 44) }
                }
                if recap.rows.count > 5 {
                    Text("and \(recap.rows.count - 5) more").font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.6)).padding(.vertical, 8)
                }
            }
            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .padding(.top, 18)
            Spacer(minLength: 16)
            HStack {
                Text("Planned with SnowWay").font(.system(size: 12, weight: .bold)).foregroundStyle(.white.opacity(0.8))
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

    #if DEBUG
    // SNOWWAY_TRIPCARD=1 writes a sample picture to the app's tmp folder for a look (path printed to the console).
    @MainActor static func writeSample() {
        let json = """
        {"token":"t","title":"Whistler","url":"https://snowway.app/trip/t","share_url":"https://snowway.app/trip/t","share_text":"",
         "resort":{"slug":"whistler-blackcomb","name":"Whistler Blackcomb"},"crew":{"token":"c","name":"Powder Hounds"},
         "dates":"Dec 10 to 14","countdown":"","over":true,"adults":4,"forecast":false,"forecast_from":"","creator":true,
         "statuses":[],"going":[],"waiting":[],"stay_path":"","calendar_url":"",
         "recap":{"title":"The trip","total_vertical_m":31200,"rows":[
           {"name":"Sam Lee","me":false,"days":4,"vertical_m":10400,"runs":38,"top_speed_ms":21},
           {"name":"Justin","me":true,"days":4,"vertical_m":9100,"runs":33,"top_speed_ms":19},
           {"name":"Maya","me":false,"days":3,"vertical_m":6900,"runs":27,"top_speed_ms":17},
           {"name":"Chris","me":false,"days":2,"vertical_m":4800,"runs":18,"top_speed_ms":16}]}}
        """
        guard let page = try? JSONDecoder().decode(TripPage.self, from: Data(json.utf8)), let r = page.recap,
              let png = render(page, r)?.pngData() else { print("SNOWWAY_TRIPCARD failed"); return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("tripcard.png")
        try? png.write(to: url)
        print("SNOWWAY_TRIPCARD \(url.path)")
    }
    #endif

    @MainActor static func render(_ page: TripPage, _ recap: TripPage.Recap) -> UIImage? {
        let renderer = ImageRenderer(content: TripShareCard(page: page, recap: recap))
        renderer.scale = 3
        return renderer.uiImage
    }
}
