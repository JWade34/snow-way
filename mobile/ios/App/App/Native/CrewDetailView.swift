import SwiftUI
import WebKit

// One crew, native: who's in, the crew's mountain this week, "Who's in?" (big until you answer, then one line),
// sharing to the group chat, and where everyone can ski. Settings (name, home mountain, trip emails, leave) in a sheet.
struct CrewPage: Codable {
    struct Member: Codable, Identifiable, Hashable { let id: Int; let name: String; let pass: String; let me: Bool }
    struct Resort: Codable, Identifiable, Hashable {
        let id: Int
        let slug: String
        let name: String
        let region: String
        let next7DaysIn: Int
        let next3DaysIn: Int
        var dailyIn: [Double]?
        enum CodingKeys: String, CodingKey { case id, slug, name, region; case next7DaysIn = "next_7_days_in"; case next3DaysIn = "next_3_days_in"; case dailyIn = "daily_in" }
        init(from d: Decoder) throws { // a missing number is 0", not a blank crew page
            let c = try d.container(keyedBy: CodingKeys.self)
            id = try c.decode(Int.self, forKey: .id); slug = try c.decode(String.self, forKey: .slug); name = try c.decode(String.self, forKey: .name)
            region = (try? c.decode(String.self, forKey: .region)) ?? ""
            next7DaysIn = (try? c.decode(Int.self, forKey: .next7DaysIn)) ?? 0
            next3DaysIn = (try? c.decode(Int.self, forKey: .next3DaysIn)) ?? 0
            dailyIn = try? c.decode([Double].self, forKey: .dailyIn)
        }
    }
    struct Option: Codable, Hashable { let key: String; let label: String }

    let token: String
    let name: String
    let url: String
    let inviteText: String
    let home: Bool
    var homeName: String?
    var emailsOn: Bool?
    let meId: Int?
    let creator: Bool
    let members: [Member]
    let lead: Resort?
    let rsvpOptions: [Option]
    let myRsvp: String?
    let rsvps: [String: [String]]
    let rankingTitle: String
    let ranking: [Resort]
    struct SeasonRow: Codable, Hashable { let name: String; let days: Int; let verticalM: Double; let me: Bool
        enum CodingKeys: String, CodingKey { case name, days, me; case verticalM = "vertical_m" } }
    var season: [SeasonRow]? // this season's ski days and vertical per member who recorded (most vertical first)
    struct NextTrip: Codable, Hashable {
        struct Place: Codable, Hashable { let slug: String; let name: String }
        let token: String
        let resort: Place
        let dates: String
        let countdown: String
        let underway: Bool
        let over: Bool
        var forecastInches: Int?
        var dailyIn: [Double]?
        var oddsPercent: Int?
        var oddsMonth: String?
        let going: [String]
        var myStatus: String?
        let stayPath: String
        enum CodingKeys: String, CodingKey {
            case token, resort, dates, countdown, underway, over, going
            case forecastInches = "forecast_inches", dailyIn = "daily_in", oddsPercent = "odds_percent", oddsMonth = "odds_month"
            case myStatus = "my_status", stayPath = "stay_path"
        }
    }
    var nextTrip: NextTrip? // most crews are one trip: it leads the screen
    // Server 12/22/2026 (optional so an older server still decodes): a crew of one leads with the invite, and with no
    // trip coming up the crew gets a one-tap weekend trip.
    var solo: Bool?
    struct StartTrip: Codable, Hashable {
        struct Place: Codable, Hashable { let slug: String; let name: String }
        let resort: Place
        let startsOn: String
        let endsOn: String
        var label: String?
        var forecastInches: Int?
        var everyone: Bool?
        var roomsFor: Int?
        enum CodingKeys: String, CodingKey {
            case resort, label, everyone
            case startsOn = "starts_on", endsOn = "ends_on", forecastInches = "forecast_inches", roomsFor = "rooms_for"
        }
    }
    // Decoded on its own: a card the app can't read is dropped, and the rest of the crew screen still loads.
    private var startTripData: Lenient<StartTrip>?
    var startTrip: StartTrip? { startTripData?.value }

    enum CodingKeys: String, CodingKey {
        case token, name, url, home, creator, members, lead, rsvps, ranking, season, solo
        case nextTrip = "next_trip", startTripData = "start_trip"
        case homeName = "home_name", emailsOn = "emails_on"
        case inviteText = "invite_text", meId = "me_id", rsvpOptions = "rsvp_options", myRsvp = "my_rsvp", rankingTitle = "ranking_title"
    }
}

@MainActor @Observable
final class CrewPageStore {
    let token: String
    var page: CrewPage?
    var failed = false
    private var saveName: String { "crew-\(token)" }

    init(token: String) {
        self.token = token
        page = SavedCopy.read(CrewPage.self, saveName) // on screen before the first frame
    }

    // The crew page as data. The phone's crew cookie (kept by the web view) says which member is "you".
    func load() async {
        var parts = URLComponents(url: NativeAPI.base, resolvingAgainstBaseURL: false)!
        parts.path = "/crew/\(token)"
        var request = URLRequest(url: parts.url!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        await Self.addCrewCookies(to: &request)
        guard let data = try? await NativeAPI.fetch(request), let p = try? JSONDecoder().decode(CrewPage.self, from: data) else {
            if page == nil { failed = true }
            return
        }
        page = p
        failed = false
        SavedCopy.write(data, as: saveName)
    }

    func answer(_ key: String) async -> Bool {
        guard let lead = page?.lead else { return false }
        var parts = URLComponents(url: NativeAPI.base, resolvingAgainstBaseURL: false)!
        parts.path = "/crew/\(token)/rsvp"
        var request = URLRequest(url: parts.url!, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("1", forHTTPHeaderField: "X-SnowWay-Native")
        request.httpBody = "resort_id=\(lead.id)&rsvp=\(key)".data(using: .utf8)
        await Self.addCrewCookies(to: &request)
        guard let data = try? await NativeAPI.fetch(request),
              (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["ok"] as? Bool == true else { return false }
        Analytics.capture("crew_rsvp", ["answer": key, "from": "native"])
        await load()
        return true
    }

    // A crew settings change: POST a form, true when the server took it (or its error message).
    func change(_ action: String, _ fields: [String: String]) async -> (ok: Bool, error: String?) {
        var parts = URLComponents(url: NativeAPI.base, resolvingAgainstBaseURL: false)!
        parts.path = "/crew/\(token)/\(action)"
        var form = URLComponents()
        form.queryItems = fields.map { URLQueryItem(name: $0.key, value: $0.value) }
        var request = URLRequest(url: parts.url!, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("1", forHTTPHeaderField: "X-SnowWay-Native")
        request.httpBody = (form.percentEncodedQuery ?? "").replacingOccurrences(of: "+", with: "%2B").data(using: .utf8)
        await Self.addCrewCookies(to: &request)
        guard let (data, response) = try? await NativeAPI.session.data(for: request) else { return (false, "That didn't go through. Check your connection.") }
        if let http = response as? HTTPURLResponse { await NativeAPI.adoptCookies(from: http) }
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { return (false, json?["error"] as? String ?? "That didn't work. Try again.") }
        Analytics.capture("crew_settings", ["change": action, "from": "native"])
        if action == "leave" { // this phone forgets the crew (the web view holds the crew cookie)
            let store = WKWebsiteDataStore.default().httpCookieStore
            for c in await store.allCookies() where c.name == "crew_\(token)" { await store.deleteCookie(c) }
            SavedCopy.remove("crew-\(token)")
            NotificationCenter.default.post(name: .snowWayReconnect, object: nil) // the Crew tab reloads its list
        } else {
            await load()
        }
        return (true, nil)
    }

    // A cookie for this host or a parent domain of it, not just any domain that happens to end the host's name.
    nonisolated static func belongs(_ c: HTTPCookie, to host: String) -> Bool {
        let d = c.domain.hasPrefix(".") ? String(c.domain.dropFirst()) : c.domain
        return (host == d || host.hasSuffix("." + d)) && (c.expiresDate.map { $0 > .now } ?? true)
    }

    static func addCrewCookies(to request: inout URLRequest) async {
        let host = NativeAPI.base.host ?? "snowway.app"
        request.httpShouldHandleCookies = false // one jar: the web view's (replies are copied back by adoptCookies)
        let cookies = await WKWebsiteDataStore.default().httpCookieStore.allCookies().filter { belongs($0, to: host) }
        let header = HTTPCookie.requestHeaderFields(with: cookies)
        for (k, v) in header { request.setValue(v, forHTTPHeaderField: k) }
    }
}

struct CrewDetailView: View {
    @State private var store: CrewPageStore
    @State private var copied = false
    @State private var changing = false
    @State private var answering: String?
    @State private var settingsOpen = false
    @State private var tripMade: PlanStore.TripMade?
    @State private var startingTrip = false
    @State private var tripFailed = false
    @AppStorage("snowway.emailSaved") private var emailSaved = false
    @Environment(\.horizontalSizeClass) private var sizeClass

    init(token: String) { _store = State(initialValue: CrewPageStore(token: token)) }

    var body: some View {
        ScrollViewReader { reader in
        ScrollView {
            if let p = store.page, sizeClass == .regular {
                // iPad: the crew and its plans on the left, the season and where to ski on the right.
                VStack(alignment: .leading, spacing: 20) {
                    header(p)
                    HStack(alignment: .top, spacing: 24) {
                        VStack(alignment: .leading, spacing: 20) {
                            first(p)
                            top(p)
                            if !solo(p) { invite(p) }
                        }
                        .frame(maxWidth: 500)
                        VStack(alignment: .leading, spacing: 20) {
                            seasonBoard(p).id("season")
                            chasing(p)
                            if !emailSaved {
                                EmailSignup(placement: "crew_page").padding(16).glassCard(22)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    footer(p)
                }
                .padding(24)
                .padding(.bottom, 24)
                .readableColumn(1180)
            } else if let p = store.page {
                VStack(alignment: .leading, spacing: 20) {
                    header(p)
                    first(p)
                    top(p)
                    seasonBoard(p).id("season")
                    if !solo(p) { invite(p) }
                    chasing(p)
                    if !emailSaved {
                        EmailSignup(placement: "crew_page").padding(16).glassCard(22)
                    }
                    footer(p)
                }
                .padding()
                .padding(.bottom, 24)
                .readableColumn()
            } else if store.failed {
                WaitingForConnection(what: "your crew", rows: 4) { await store.load() }.padding(.top, 20)
            } else {
                VStack(spacing: 16) { LoadingBlock(height: 120); LoadingBlock(height: 200, radius: 26); LoadingRows(count: 4) }.padding()
            }
        }
        .background { SkyBackground(mood: mood, height: 480).ignoresSafeArea() }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .refreshable { await store.load() }
        .task { await store.load() }
        .sheet(isPresented: $settingsOpen) {
            if let p = store.page { CrewSettingsSheet(store: store, page: p) }
        }
        .onAppear { Analytics.screen("crew_page") }
        .sheet(item: $tripMade) { made in TripReadyView(made: made) { tripMade = nil } }
        .alert("That didn't go through", isPresented: $tripFailed) { Button("OK", role: .cancel) {} } message: {
            Text("Check your connection and try again.")
        }
        .sensoryFeedback(.success, trigger: copied) { _, now in now }
        .animation(.snappy, value: store.page?.myRsvp)
        .animation(.snappy, value: changing)
        .tint(.white)
        .preferredColorScheme(.dark)
        #if DEBUG
        .task { // SNOWWAY_SCROLL=season: screenshots of the crew leaderboard
            if ProcessInfo.processInfo.environment["SNOWWAY_SCROLL"] == "season" {
                try? await Task.sleep(for: .seconds(2)); withAnimation { reader.scrollTo("season", anchor: .top) }
            }
        }
        #endif
        }
    }

    private var mood: SkyMood {
        guard let l = store.page?.lead else { return .cloudy }
        return SkyMood.of(week: l.next7DaysIn, three: l.next3DaysIn, todaySnow: l.dailyIn?.first ?? 0, todaySky: nil)
    }

    // Name and who's in, centered.
    private func header(_ p: CrewPage) -> some View {
        VStack(spacing: 10) {
            Text("SKI CREW").font(.caption.weight(.heavy)).tracking(2).foregroundStyle(Brand.label)
            Text(p.name).font(.largeTitle.weight(.heavy)).multilineTextAlignment(.center)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { memberChips(p) }   // one line, centered
                memberSummary(p)                        // too many for one line: faces and a count, never two rows
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    @ViewBuilder private func memberChips(_ p: CrewPage) -> some View {
                ForEach(p.members) { m in
                    HStack(spacing: 4) {
                        Text(m.name).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        Text(m.pass).font(.subheadline).foregroundStyle(Brand.label)
                        if m.me { Text("(you)").font(.subheadline).foregroundStyle(Brand.label) }
                    }
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(.white.opacity(m.me ? 0.16 : 0.08), in: Capsule())
                }
    }

    // Overlapping initials (you in white) and one line: "5 skiers · 3 Ikon, 1 Epic, 1 Indy".
    private func memberSummary(_ p: CrewPage) -> some View {
        let shown = Array(p.members.sorted { $0.me && !$1.me }.prefix(7))
        let extra = p.members.count - shown.count
        return VStack(spacing: 8) {
            HStack(spacing: -10) {
                ForEach(shown) { m in face(String(m.name.prefix(1)).uppercased(), me: m.me) }
                if extra > 0 { face("+\(extra)", me: false, more: true) }
            }
            .dynamicTypeSize(.large) // fixed-size circles: the letters stay inside them at every text size
            Text(passLine(p.members)).font(.subheadline.weight(.semibold)).foregroundStyle(Brand.label)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(p.members.map { "\($0.name), \($0.pass)" }.joined(separator: "; "))
    }

    private func face(_ text: String, me: Bool, more: Bool = false) -> some View {
        let fill: Color = more ? Color.white.opacity(0.16) : (me ? Color.white : Brand.ice)
        return Text(text).font(more ? .subheadline.weight(.bold) : .headline.weight(.heavy))
            .foregroundStyle(more ? Color.white : Brand.ink)
            .frame(width: 40, height: 40).background(fill, in: Circle())
            .overlay(Circle().strokeBorder(Brand.ink, lineWidth: 3))
    }

    // "5 skiers · 3 Ikon, 1 Epic, 1 Indy": the biggest group first.
    private func passLine(_ members: [CrewPage.Member]) -> String {
        var counts: [String: Int] = [:]
        for m in members { counts[m.pass, default: 0] += 1 }
        let sorted = counts.sorted { a, b in a.value != b.value ? a.value > b.value : a.key < b.key }
        let parts = sorted.map { pair -> String in
            let label = pair.key == "No pass" ? "no pass" : pair.key
            return "\(pair.value) \(label)"
        }
        return "\(members.count) skiers · " + parts.joined(separator: ", ")
    }

    // Not answered yet: the question, big, near the top.
    private func whosInAsk(_ p: CrewPage, _ lead: CrewPage.Resort) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Who's in for \(lead.name)?").font(.title3.weight(.bold))
            Text("\(lead.next7DaysIn)″ of snow in the next 7 days. Answers reset after a week.").font(.subheadline).foregroundStyle(Brand.label)
            HStack(spacing: 8) {
                ForEach(p.rsvpOptions, id: \.key) { o in
                    let on = p.myRsvp == o.key
                    Button {
                        answering = o.key
                        Task {
                            _ = await store.answer(o.key)
                            answering = nil
                            changing = false
                        }
                    } label: {
                        HStack(spacing: 6) {
                            if answering == o.key { ProgressView().controlSize(.mini).tint(on ? Brand.ink : .white) }
                            Text(o.label).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 11)
                        .foregroundStyle(on || o.key == "in" ? Brand.ink : .white)
                        .background(on || o.key == "in" ? Color.white : Color.white.opacity(0.1), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(answering != nil)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .sensoryFeedback(.selection, trigger: answering)
            answers(p)
        }
        .padding(18)
        .glassCard(22)
    }

    // Answered: one quiet line, with a way to change it.
    private func whosInLine(_ p: CrewPage, _ lead: CrewPage.Resort) -> some View {
        let label = p.rsvpOptions.first { $0.key == p.myRsvp }?.label ?? ""
        let mine = p.myRsvp == "in" ? "You're in for \(lead.name)" : p.myRsvp == "maybe" ? "You're a maybe for \(lead.name)" : "You can't make \(lead.name)"
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: p.myRsvp == "in" ? "checkmark.circle.fill" : p.myRsvp == "maybe" ? "questionmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(.white)
                Text(mine).font(.subheadline.weight(.semibold))
                Spacer()
                Button("Change") { changing = true }.font(.subheadline.weight(.semibold)).foregroundStyle(Brand.label)
                    .accessibilityLabel("Change your answer, now \(label)")
            }
            answers(p)
        }
        .padding(14)
        .glassCard(18)
    }

    @ViewBuilder private func answers(_ p: CrewPage) -> some View {
        let lines = p.rsvpOptions.compactMap { o in p.rsvps[o.key].map { "\(o.label): \($0.formatted(.list(type: .and)))" } }
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(lines, id: \.self) { Text($0).font(.footnote).foregroundStyle(Brand.label) }
            }
        }
    }

    // The crew's mountain this week, big.
    private func leadCard(_ p: CrewPage, _ lead: CrewPage.Resort) -> some View {
        Button { open(lead.slug) } label: {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(p.home ? "OUR MOUNTAIN" : "THIS WEEK'S PICK").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Brand.label)
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Brand.label)
                }
                HStack(alignment: .lastTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lead.name).font(.title.weight(.bold)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.7)
                        Text(lead.region).font(.subheadline).foregroundStyle(Brand.label)
                    }
                    Spacer(minLength: 12)
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(lead.next7DaysIn.inches).font(.snowNumber(60))
                            .foregroundStyle(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                            .shadow(color: Brand.snow.opacity(0.35), radius: 16, y: 4)
                        Text("next 7 days").font(.caption.weight(.semibold)).foregroundStyle(Brand.label)
                    }
                }
                if let d = lead.dailyIn { SnowBars(values: d, height: 44, barWidth: 10) }
            }
            .padding(20)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .glassCard(26)
        .accessibilityLabel("\(p.home ? "Our mountain" : "This week's pick"): \(lead.name), \(lead.next7DaysIn) inches in the next 7 days")
        .accessibilityHint("Shows the full forecast")
    }

    // The top of the crew: its trip when it has one (most crews are one trip: same place, same dates, same rental).
    // A crew with a home mountain keeps that mountain up top. Anyone else gets "Where's the crew headed?".
    @ViewBuilder private func top(_ p: CrewPage) -> some View {
        if let trip = p.nextTrip {
            tripCard(p, trip)
        } else if p.home, let lead = p.lead {
            weeklyPick(p, lead)
            if p.startTrip == nil { planCard(p, primary: false) }
        } else if p.startTrip == nil {
            planCard(p, primary: true)
        }
    }

    // Under the header: a crew of one gets the invite first (a crew is friends), then the one-tap weekend trip.
    @ViewBuilder private func first(_ p: CrewPage) -> some View {
        if solo(p) { invite(p) }
        if let offer = p.startTrip { startTripCard(p, offer) }
    }

    private func solo(_ p: CrewPage) -> Bool { p.solo ?? (p.members.count < 2) }

    // No trip coming up: this weekend at the crew's best mountain, made in one tap. The same trip-made sheet as the
    // Plan tab follows, to send it to the group chat.
    private func startTripCard(_ p: CrewPage, _ offer: CrewPage.StartTrip) -> some View {
        let inches = offer.forecastInches ?? 0
        let perks = ["Who's in, with one tap each", "Snow alerts for your dates",
                     "Rooms for \(offer.roomsFor ?? max(p.members.count, 2)), and flights from each person's airport"]
        return VStack(alignment: .leading, spacing: 12) {
            if let label = offer.label {
                Text(label).font(.caption.weight(.heavy)).tracking(1.5).textCase(.uppercase).foregroundStyle(Brand.snow)
            }
            Text(inches > 0 ? "\(offer.resort.name): \(inches)″ forecast" : offer.resort.name)
                .font(.title2.weight(.heavy)).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
            if offer.everyone == true {
                Text("On everyone's pass.").font(.subheadline.weight(.semibold)).foregroundStyle(Brand.label)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Make it a trip and you get:").font(.subheadline).foregroundStyle(Brand.label)
                ForEach(perks, id: \.self) { line in
                    Label { Text(line).fixedSize(horizontal: false, vertical: true) } icon: {
                        Image(systemName: "checkmark").font(.footnote.weight(.bold)).foregroundStyle(Brand.snow)
                    }
                    .font(.subheadline).foregroundStyle(.white)
                }
            }
            Button { makeTrip(p, offer) } label: {
                HStack(spacing: 8) {
                    if startingTrip { ProgressView().tint(Brand.ink) }
                    Label("Start a \(offer.resort.name) trip", systemImage: "paperplane.fill").lineLimit(2).minimumScaleFactor(0.8)
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(startingTrip)
            .accessibilityHint("Makes a trip page you can share")
            Button {
                Analytics.capture("crew_plan_tapped", ["crew_size": p.members.count, "primary": false, "from": "start_trip"])
                AppShell.planWithCrew(p.token)
            } label: {
                Text("Other dates or places").font(.subheadline.weight(.semibold)).foregroundStyle(Brand.label)
                    .frame(maxWidth: .infinity).padding(.vertical, 4).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .glassCard(24)
    }

    private func makeTrip(_ p: CrewPage, _ offer: CrewPage.StartTrip) {
        guard !startingTrip else { return }
        Analytics.capture("crew_start_trip", ["resort": offer.resort.slug, "crew_size": p.members.count, "solo": solo(p),
                                              "forecast_inches": offer.forecastInches ?? 0])
        startingTrip = true
        Task {
            if let made = await PlanStore.makeTrip(resort: offer.resort.slug, startsOn: offer.startsOn, endsOn: offer.endsOn, crew: p.token) {
                tripMade = made
                NotificationCenter.default.post(name: .snowWayTripsChanged, object: made.token) // the Plan tab lists it
                await store.load()
            } else {
                tripFailed = true
            }
            startingTrip = false
        }
    }

    // The lead resort and "Who's in" for it, the week-by-week way to ski together.
    @ViewBuilder private func weeklyPick(_ p: CrewPage, _ lead: CrewPage.Resort) -> some View {
        if p.meId != nil, p.myRsvp == nil || changing { whosInAsk(p, lead) }
        leadCard(p, lead)
        if p.meId != nil, p.myRsvp != nil, !changing { whosInLine(p, lead) }
    }

    // No trip yet: pick the place and the dates, and everyone sees the snow for those days and says if they're in.
    private func planCard(_ p: CrewPage, primary: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if primary {
                Text("Where's the crew headed?").font(.title2.weight(.heavy)).foregroundStyle(.white)
                Text("Pick the mountain and your dates. Everyone sees the snow for those days, says if they're in, and finds a place to stay together.")
                    .font(.subheadline).foregroundStyle(Brand.label).fixedSize(horizontal: false, vertical: true)
            }
            Button {
                Analytics.capture("crew_plan_tapped", ["crew_size": p.members.count, "primary": primary])
                AppShell.planWithCrew(p.token)
            } label: {
                Label(primary ? "Plan the trip" : "Plan a trip with this crew", systemImage: "calendar.badge.plus")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .padding(primary ? 18 : 0)
        .modifier(GlassIf(on: primary, radius: 24))
    }

    // The crew's trip, big: where and when, the snow for those dates, who's in, and the two next steps.
    private func tripCard(_ p: CrewPage, _ t: CrewPage.NextTrip) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Button {
                Analytics.capture("crew_trip_opened", ["from": "crew_page"])
                AppShell.openTrip(t.token)
            } label: {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(t.over ? "YOUR LAST TRIP" : t.underway ? "ON THE TRIP" : "YOUR TRIP").font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(Brand.label)
                        Spacer()
                        Text(t.countdown).font(.caption.weight(.bold)).foregroundStyle(Brand.ink)
                            .padding(.horizontal, 10).padding(.vertical, 4).background(Brand.snow, in: Capsule())
                    }
                    HStack(alignment: .lastTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(t.resort.name).font(.title.weight(.bold)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.7)
                            Text(t.dates).font(.subheadline.weight(.semibold)).foregroundStyle(Brand.label)
                        }
                        Spacer(minLength: 12)
                        if let inches = t.forecastInches, !t.over {
                            VStack(alignment: .trailing, spacing: 0) {
                                Text(inches.inches).font(.snowNumber(56))
                                    .foregroundStyle(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                                    .shadow(color: Brand.snow.opacity(0.35), radius: 16, y: 4)
                                Text("on your dates").font(.caption.weight(.semibold)).foregroundStyle(Brand.label)
                            }
                        }
                    }
                    if let d = t.dailyIn, !t.over, d.count > 1 { SnowBars(values: d, height: 40, barWidth: 12) }
                    if t.forecastInches == nil, !t.over {
                        Text(t.oddsPercent.map { pct in "Too far out for a forecast. In \(t.oddsMonth ?? "that month"), \(pct)% of days get an inch or more of new snow here." }
                             ?? "The forecast for your dates shows up two weeks out.")
                            .font(.footnote).foregroundStyle(Brand.label).fixedSize(horizontal: false, vertical: true)
                    }
                    Label(goingLine(t), systemImage: "person.2.fill").font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the trip")
            if t.over {
                Button { AppShell.openTrip(t.token) } label: { Label("See how the trip went", systemImage: "chart.bar.fill") }
                    .buttonStyle(PrimaryButtonStyle())
            } else {
                Button { AppShell.openTrip(t.token) } label: {
                    Label(t.myStatus == nil ? "Are you in?" : "Open the trip", systemImage: t.myStatus == nil ? "hand.raised.fill" : "arrow.right.circle.fill")
                }
                .buttonStyle(PrimaryButtonStyle())
                if !t.underway {
                    Button {
                        Analytics.capture("stay_tapped", ["resort": t.resort.slug, "from": "crew_trip", "storm_dates": false])
                        AppShell.openWeb(t.stayPath)
                    } label: {
                        Label("Places to stay for the crew", systemImage: "bed.double.fill")
                            .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .glassButton()
                }
            }
        }
        .padding(20)
        .glassCard(26)
    }

    private func goingLine(_ t: CrewPage.NextTrip) -> String {
        if t.going.isEmpty { return "Nobody's said they're in yet" }
        let names = t.going.prefix(4).joined(separator: ", ")
        return t.going.count > 4 ? "In: \(names) and \(t.going.count - 4) more" : "In: \(names)"
    }

    // At the bottom, for crews that chase snow week to week: this week's pick, "Who's in", and where passes overlap.
    @ViewBuilder private func chasing(_ p: CrewPage) -> some View {
        let pickUpTop = p.nextTrip == nil && p.home
        if let lead = p.lead, !pickUpTop {
            VStack(alignment: .leading, spacing: 12) {
                Text("Chasing snow this week?").font(.title3.weight(.bold))
                weeklyPick(p, lead)
            }
        }
        if p.nextTrip != nil, p.home, p.startTrip == nil { planCard(p, primary: false) } // a home crew on a trip can still plan the next one
        ranking(p)
    }

    private func invite(_ p: CrewPage) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(solo(p) ? "Get your crew in" : "Invite more friends").font(.title3.weight(.bold))
            Text("Anyone with the link can join. No app or account needed; each friend adds their pass.").font(.subheadline).foregroundStyle(Brand.label)
            Button {
                Analytics.capture("crew_share_tapped", ["from": "crew_page"])
                ShareSheet.present(url: URL(string: p.url) ?? URL(string: "https://snowway.app/crew/\(p.token)")!,
                                   text: p.inviteText.replacingOccurrences(of: p.url, with: "").trimmingCharacters(in: .whitespaces),
                                   event: "crew_invite_sent", from: "crew_page")
            } label: {
                Label("Share to group chat", systemImage: "message.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            Button {
                UIPasteboard.general.string = p.url
                copied = true
                Task { try? await Task.sleep(for: .seconds(2)); copied = false }
            } label: {
                Label(copied ? "Copied" : "Copy link", systemImage: copied ? "checkmark" : "link")
                    .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 6)
                    .contentTransition(.symbolEffect(.replace))
            }
            .glassButton()
        }
        .padding(18)
        .glassCard(22)
    }

    // The crew's season: days and vertical from everyone's recorded ski days. Hidden until someone records a day, so a
    // new crew opens on its trip and the invite, not an empty box.
    @ViewBuilder private func seasonBoard(_ p: CrewPage) -> some View {
        let rows = p.season ?? []
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("This season").font(.title3.weight(.bold))
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { i, r in
                        HStack(spacing: 12) {
                            Text("\(i + 1)").font(.snowNumber(15, weight: .bold)).foregroundStyle(i == 0 ? Brand.snow : Brand.muted).frame(width: 24)
                            Text(r.me ? "\(r.name) (you)" : r.name).font(.body.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                            Spacer()
                            VStack(alignment: .trailing, spacing: 1) {
                                Text(Units.vertical(r.verticalM)).font(.snowNumber(17, weight: .bold)).foregroundStyle(.white)
                                Text("\(r.days) \(r.days == 1 ? "day" : "days")").font(.caption).foregroundStyle(Brand.label)
                            }
                        }
                        .padding(.horizontal, 14).padding(.vertical, 11)
                        .accessibilityElement(children: .combine)
                        if i < rows.count - 1 { Divider().overlay(.white.opacity(0.08)).padding(.leading, 50) }
                    }
                }
                .glassCard(20)
            }
        }
    }

    @ViewBuilder private func ranking(_ p: CrewPage) -> some View {
        if !p.ranking.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(p.rankingTitle).font(.title3.weight(.bold))
                VStack(spacing: 0) {
                    ForEach(Array(p.ranking.enumerated()), id: \.element.id) { i, r in
                        Button { open(r.slug) } label: {
                            HStack(spacing: 12) {
                                Text("\(i + 1)").font(.snowNumber(15, weight: .bold)).foregroundStyle(Brand.muted).frame(width: 24)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(r.name).font(.body.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                                    Text(r.region).font(.footnote).foregroundStyle(Brand.muted).lineLimit(1)
                                }
                                Spacer()
                                Text(r.next7DaysIn.inches).font(.snowNumber(22)).foregroundStyle(r.next7DaysIn > 0 ? Brand.snow : Brand.muted)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(i + 1), \(r.name), \(r.next7DaysIn) inches in the next 7 days")
                        if i < p.ranking.count - 1 { Divider().overlay(.white.opacity(0.1)).padding(.leading, 52) }
                    }
                }
                .glassCard(22)
            }
        }
    }

    private func footer(_ p: CrewPage) -> some View {
        VStack(spacing: 12) {
            Button { settingsOpen = true } label: {
                Label(p.creator ? "Crew settings: name, home mountain, emails" : "Crew settings: emails, leave", systemImage: "gearshape")
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(Brand.label)
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private func open(_ slug: String) {
        AppShell.push(ResortDetailView(slug: slug))
    }
}

// Crew settings, native. The crew's maker can rename it and set its home mountain; anyone can get trip updates by
// email or leave.
struct CrewSettingsSheet: View {
    let store: CrewPageStore
    let page: CrewPage
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var email = ""
    @State private var homeQuery = ""
    @State private var homeResults: [PowderRow] = []
    @State private var busy: String?
    @State private var note: String?
    @State private var problem: String?
    @State private var confirmLeave = false

    var body: some View {
        NavigationStack {
            Form {
                if page.creator {
                    Section("Crew name") {
                        TextField("Crew name", text: $name).submitLabel(.done).onSubmit { save("rename", ["name": name]) }
                        Button("Save name") { save("rename", ["name": name]) }
                            .disabled(busy != nil || name.trimmingCharacters(in: .whitespaces).isEmpty || name == page.name)
                    }
                    Section {
                        if let home = page.homeName {
                            LabeledContent("Now", value: home)
                            Button("No home mountain, follow the snow", role: .destructive) { save("home", ["remove": "1"]) }.disabled(busy != nil)
                        }
                        TextField("Search resorts", text: $homeQuery).autocorrectionDisabled()
                        ForEach(homeResults.prefix(5)) { r in
                            Button { homeQuery = ""; save("home", ["resort_slug": r.slug]) } label: {
                                LabeledContent(r.name, value: r.region)
                            }
                            .disabled(busy != nil)
                        }
                    } header: { Text("Home mountain") } footer: {
                        Text("With a home mountain, the crew page leads with it. Without one, it leads with your next trip.")
                    }
                }
                Section {
                    if page.emailsOn == true {
                        Label("You get this crew's trip updates by email.", systemImage: "checkmark.circle.fill")
                    } else {
                        TextField("you@email.com", text: $email)
                            .keyboardType(.emailAddress).textContentType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled()
                        Button("Email me trip updates") { save("email", ["email": email]) }
                            .disabled(busy != nil || !email.contains("@"))
                    }
                } header: { Text("Trip updates by email") } footer: {
                    Text("When someone plans a trip or says they're in. Unsubscribe from any email.")
                }
                if page.meId != nil {
                    Section {
                        Button("Leave this crew", role: .destructive) { confirmLeave = true }.disabled(busy != nil)
                    }
                }
                if let note { Section { Label(note, systemImage: "checkmark.circle.fill").foregroundStyle(Brand.snow) } }
                if let problem { Section { Text(problem).foregroundStyle(Brand.amber) } }
            }
            .scrollContentBackground(.hidden)
            .background(Brand.ink.ignoresSafeArea())
            .navigationTitle("Crew settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    if busy != nil { ProgressView() } else { Button("Done") { dismiss() } }
                }
            }
            .task(id: homeQuery) {
                let q = homeQuery.trimmingCharacters(in: .whitespaces)
                guard q.count >= 2 else { homeResults = []; return }
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled else { return }
                homeResults = (try? await NativeAPI.search(q)) ?? []
            }
            .confirmationDialog("Leave \(page.name)?", isPresented: $confirmLeave, titleVisibility: .visible) {
                Button("Leave crew", role: .destructive) { save("leave", [:]) }
            } message: { Text("You can join again from the crew's link.") }
        }
        .onAppear { name = page.name; Analytics.screen("crew_settings") }
        .sensoryFeedback(.success, trigger: note) { _, now in now != nil }
        .tint(.white)
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
    }

    private func save(_ action: String, _ fields: [String: String]) {
        guard busy == nil else { return }
        busy = action
        problem = nil
        note = nil
        Task {
            let result = await store.change(action, fields)
            busy = nil
            guard result.ok else { problem = result.error; return }
            switch action {
            case "leave": dismiss(); AppShell.pop()
            case "email": note = "Done. Trip updates for this crew will come by email."; email = ""
            case "rename": note = "Saved."
            default: note = "Saved."
            }
        }
    }
}

// A glass card only when asked: the plan card is a card when it leads the crew, a plain button under the pick otherwise.
private struct GlassIf: ViewModifier {
    let on: Bool
    let radius: CGFloat
    func body(content: Content) -> some View {
        if on { content.glassCard(radius) } else { content }
    }
}

// A value that decodes to nil instead of failing everything around it.
struct Lenient<T: Codable & Hashable>: Codable, Hashable {
    let value: T?
    init(from decoder: Decoder) throws { value = try? T(from: decoder) }
    func encode(to encoder: Encoder) throws { try value.encode(to: encoder) }
}
