import CoreLocation
import SwiftUI

// The Plan tab, native: "where should we go, and when?" Your crew trips first, then the planner (dates, where, who's
// going), ranked by the snow forecast for those dates (or the measured odds of a powder day further out), the same
// ranking as snowway.app/plan. Then the trip-planning guides.

struct PlanFeed: Decodable {
    struct DateOption: Decodable, Hashable, Identifiable {
        let key: String
        let label: String
        let startsOn: String
        let endsOn: String
        var id: String { key + startsOn }
        var start: Date { NativeAPI.dayFormatter.date(from: startsOn) ?? .now }
        var end: Date { NativeAPI.dayFormatter.date(from: endsOn) ?? .now }
        enum CodingKeys: String, CodingKey { case key, label; case startsOn = "starts_on"; case endsOn = "ends_on" }
    }
    struct Pick: Decodable, Identifiable, Hashable {
        let slug: String
        let name: String
        let region: String
        let airport: String?
        let kind: String
        let value: Int?
        let coverage: String?
        let everyone: Bool
        let yourPick: Bool
        // Trip facts (server 12/20/2026; optional so an older server still decodes).
        let airportName: String?
        let opening: String?
        let liftTicket: Int?
        let liftTicketsPath: String?
        let liftTicketLine: String?
        let stayPath: String?
        var id: String { slug }
        enum CodingKeys: String, CodingKey {
            case slug, name, region, airport, kind, value, coverage, everyone, opening
            case yourPick = "your_pick", airportName = "airport_name", liftTicket = "lift_ticket"
            case liftTicketsPath = "lift_tickets_path", liftTicketLine = "lift_ticket_line", stayPath = "stay_path"
        }
    }
    let dateOptions: [DateOption]
    let when: DateOption
    let whereLabel: String?
    let whereMissed: Bool
    let forecast: Bool
    let month: String
    let maxDays: Int
    let places: [String]?
    let placeResorts: [PlaceGroup]?
    let picks: [Pick]
    let gearPath: String? // "Gear reviewers like": the seasonal gear guide, as on the website
    let nearby: [Nearby]? // the resorts closest to the phone, for "Where are you headed?"
    struct Nearby: Decodable, Hashable, Identifiable { let slug: String; let name: String; let region: String; let miles: Int; var id: String { slug } }
    struct PlaceGroup: Codable, Hashable, Identifiable {
        struct Resort: Codable, Hashable, Identifiable { let name: String; let slug: String; var id: String { slug } }
        let state: String
        let resorts: [Resort]
        var id: String { state }
    }
    enum CodingKeys: String, CodingKey {
        case when, forecast, month, places, picks, nearby
        case placeResorts = "place_resorts"
        case dateOptions = "date_options"
        case whereLabel = "where_label"
        case whereMissed = "where_missed"
        case maxDays = "max_days"
        case gearPath = "gear_path"
    }
}

// The one-line previews under the "Plan the trip" rows, shared by the Plan tab and the trip page.
enum PlanRows {
    static let whereToStay = "Where to base yourself"
    static let packing = "What to bring"
    static let wear = "Layers for cold days"
    static let gear = "Picks with strong reviews"
}

struct TripSummary: Decodable, Identifiable {
    let token: String
    let url: String
    let resort: String
    let slug: String
    let crew: String
    let dates: String
    let countdown: String
    let going: Int
    let members: Int
    let waiting: [String]
    var crewToken: String?
    var startsOn: String?
    var endsOn: String?
    var id: String { token }
    enum CodingKeys: String, CodingKey {
        case token, url, resort, slug, crew, dates, countdown, going, members, waiting
        case crewToken = "crew_token", startsOn = "starts_on", endsOn = "ends_on"
    }
}

struct GuideList: Decodable {
    struct Starter: Decodable, Identifiable { let symbol: String; let title: String; let blurb: String; let path: String; var id: String { path } }
    struct Topic: Decodable, Identifiable { let name: String; let path: String; let count: Int; var id: String { path } }
    let starters: [Starter]
    let topics: [Topic]
}

@MainActor @Observable
final class PlanStore {
    enum Phase: Equatable { case loading, loaded, failed }
    var phase: Phase = .loading
    var feed: PlanFeed?
    var places: [String] = []
    var placeResorts: [PlanFeed.PlaceGroup] = []
    var trips: [TripSummary] = []
    var guides: GuideList?

    // What you picked.
    var whenKey: String?
    var custom: (from: Date, to: Date)?
    // The place you're headed. Kept between launches: once you pick Vail, the tab opens on your Vail trip.
    var place = UserDefaults.standard.string(forKey: PlanStore.placeKey) ?? "" { // "" = not picked yet, or anywhere
        didSet { UserDefaults.standard.set(place, forKey: PlanStore.placeKey) }
    }
    static let placeKey = "plan.place"
    // No place yet: the tab asks "Where are you headed?" first (Justin 12/20: most people already know). "Go where the
    // snow is" shows the ranked picks instead, until you pick a place.
    var browsingSnow = false
    var asking: Bool { place.isEmpty && !browsingSnow }
    var crewToken: String? // nil = just me
    var pass: PassChoice = .saved
    // Where ties go to the closest: the place picked on Near me, else the phone's last fix, else the time zone's city.
    private let near: CLLocationCoordinate2D = {
        if let data = UserDefaults.standard.data(forKey: NearMeStore.homeKey),
           let home = try? JSONDecoder().decode(NearMeStore.Home.self, from: data) {
            return CLLocationCoordinate2D(latitude: home.lat, longitude: home.lng)
        }
        return CLLocationManager().location?.coordinate ?? TimeZoneCity.guess().coordinate
    }()

    // The last answer to the current question is on screen before the first frame; load() then only asks the
    // server when it's due.
    init() {
        if let saved = SavedCopy.read(PlanFeed.self, SavedCopy.key("plan_api_app_plan", query())) {
            feed = saved
            places = saved.places ?? []
            placeResorts = saved.placeResorts ?? []
            phase = .loaded
        }
        guides = SavedCopy.read(GuideList.self, SavedCopy.key("plan_api_app_guides", []))
    }

    // The question as the server sees it (also the saved copy's name).
    private func query() -> [URLQueryItem] {
        var items = [URLQueryItem(name: "limit", value: "8"), URLQueryItem(name: "places", value: "1")]
        if let custom {
            items += [URLQueryItem(name: "starts_on", value: NativeAPI.dayFormatter.string(from: custom.from)),
                      URLQueryItem(name: "ends_on", value: NativeAPI.dayFormatter.string(from: custom.to))]
        } else if let whenKey {
            items.append(URLQueryItem(name: "when", value: whenKey))
        }
        if !place.isEmpty { items.append(URLQueryItem(name: "where", value: place)) }
        else { items.append(URLQueryItem(name: "nearby", value: "1")) }
        if let crewToken { items.append(URLQueryItem(name: "crew", value: crewToken)) }
        else if let p = pass.apiValue { items.append(URLQueryItem(name: "pass", value: p)) }
        // Roughly where you are (the last fix if location is on, else the time zone's city), to the nearest ~7 miles:
        // resorts with the same snow then rank closest first.
        items += [URLQueryItem(name: "lat", value: String(format: "%.1f", near.latitude)),
                  URLQueryItem(name: "lng", value: String(format: "%.1f", near.longitude))]
        return items
    }

    func load(force: Bool = false) async {
        if feed == nil { phase = .loading }
        let items = query()
        do {
            let f = try await Self.get("/api/app/plan", items, as: PlanFeed.self, force: force)
            guard items == query() else { return } // the question changed while this answer was on its way
            feed = f
            feedQuery = items
            if let p = f.places { places = p }
            if let g = f.placeResorts { placeResorts = g }
            phase = .loaded
        } catch {
            if feed == nil { phase = .failed }
        }
    }

    func loadExtras(crewTokens: [String]) async {
        if let g = try? await Self.get("/api/app/guides", [], as: GuideList.self) { guides = g }
        struct Trips: Decodable { let trips: [TripSummary] }
        guard !crewTokens.isEmpty else { trips = []; return }
        trips = (try? await Self.get("/api/app/trips", [URLQueryItem(name: "tokens", value: crewTokens.joined(separator: ","))], as: Trips.self))?.trips ?? []
    }

    // snowway.app/plan with the same choices, where "Start this trip" makes the trip page for the crew.
    struct TripMade: Decodable, Identifiable {
        let token: String
        let url: String
        let shareUrl: String
        let title: String
        let dates: String
        let shareText: String
        let crewToken: String
        let claimPath: String?
        var resort: String?
        var crewName: String?
        var askName: Bool? // this phone's crew member has no name yet: ask before the first invite (server 12/22/2026)
        var id: String { token }
        enum CodingKeys: String, CodingKey { case token, url, title, dates, resort; case shareUrl = "share_url", shareText = "share_text", crewToken = "crew_token", claimPath = "claim_path", crewName = "crew_name", askName = "ask_name" }
    }

    // Makes the trip (for the crew, or a new one just for you) in one step, as the website does.
    func startTrip(_ pick: PlanFeed.Pick) async -> TripMade? {
        guard let f = feed, feedQuery == query() else { return nil } // never a trip for an old answer's dates
        guard let made = await Self.makeTrip(resort: pick.slug, startsOn: f.when.startsOn, endsOn: f.when.endsOn, crew: crewToken) else { return nil }
        madeHere["\(made.crewToken)|\(pick.slug)|\(f.when.startsOn)|\(f.when.endsOn)"] = made.token
        if crewToken == nil { crewToken = made.crewToken } // "just me" made a crew for this trip: plan for it from now on
        return made
    }

    // POST /plan: the trip, for the crew (or a new crew just for you when crew is nil). Also the crew screen's
    // one-tap weekend trip.
    static func makeTrip(resort slug: String, startsOn: String, endsOn: String, crew crewToken: String?) async -> TripMade? {
        let tapKey = UUID().uuidString // one per tap: the server answers a repeat with the trip it already made
        var parts = URLComponents(url: NativeAPI.base, resolvingAgainstBaseURL: false)!
        parts.path = "/plan"
        var form = URLComponents()
        form.queryItems = [URLQueryItem(name: "resort", value: slug), URLQueryItem(name: "starts_on", value: startsOn),
                           URLQueryItem(name: "ends_on", value: endsOn), URLQueryItem(name: "idem", value: tapKey)]
            + (crewToken.map { [URLQueryItem(name: "crew", value: $0)] } ?? [])
        var request = URLRequest(url: parts.url!, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("1", forHTTPHeaderField: "X-SnowWay-Native")
        request.setValue("SnowWay/2 (iPhone) SnowWayApp/1.0 (iOS) SnowWayTabs/1", forHTTPHeaderField: "User-Agent")
        request.httpBody = form.percentEncodedQuery?.data(using: .utf8)
        await CrewPageStore.addCrewCookies(to: &request) // you, in your crew
        guard let data = try? await NativeAPI.fetch(request), let made = try? JSONDecoder().decode(TripMade.self, from: data) else { return nil }
        if let claim = made.claimPath { AppShell.rememberCrew(claimPath: claim) } // the phone remembers the crew
        return made
    }

    // A trip this crew already has for this resort and these dates (from Your trips, or one just made here).
    func existingTrip(_ pick: PlanFeed.Pick) -> String? {
        guard let f = feed else { return nil }
        guard let crewToken else { // "just me": any trip of yours to this resort on these dates
            return trips.first { $0.slug == pick.slug && $0.startsOn == f.when.startsOn && $0.endsOn == f.when.endsOn }?.token
        }
        if let made = madeHere["\(crewToken)|\(pick.slug)|\(f.when.startsOn)|\(f.when.endsOn)"] { return made }
        return trips.first { $0.crewToken == crewToken && $0.slug == pick.slug && $0.startsOn == f.when.startsOn && $0.endsOn == f.when.endsOn }?.token
    }
    var madeHere: [String: String] = [:]
    private var feedQuery: [URLQueryItem] = []

    func startPath(_ pick: PlanFeed.Pick) -> String {
        guard let f = feed else { return "/plan" }
        var parts = URLComponents()
        parts.path = "/plan"
        var q = [URLQueryItem(name: "where", value: pick.name)]
        if f.when.key == "custom" {
            q += [URLQueryItem(name: "starts_on", value: f.when.startsOn), URLQueryItem(name: "ends_on", value: f.when.endsOn)]
        } else {
            q.append(URLQueryItem(name: "when", value: f.when.key))
        }
        if let crewToken { q.append(URLQueryItem(name: "crew", value: crewToken)) }
        else {
            q.append(URLQueryItem(name: "crew", value: "none"))
            if let p = pass.apiValue { q.append(URLQueryItem(name: "pass", value: p)) }
        }
        parts.queryItems = q
        parts.fragment = "picks"
        return parts.string ?? "/plan"
    }

    // The resort's places-to-stay page for these dates (it has the flights too). Opened in the in-app browser, on
    // snowway.app, so the booking links work as affiliate links.
    func stayURL(_ pick: PlanFeed.Pick) -> URL {
        var parts = URLComponents(url: SnowWayAPI.base, resolvingAgainstBaseURL: false)!
        parts.path = "/resorts/\(pick.slug)/stay"
        var q = [URLQueryItem(name: "utm_source", value: "ios_app"), URLQueryItem(name: "utm_medium", value: "app"),
                 URLQueryItem(name: "utm_campaign", value: "plan")]
        if let f = feed { q += [URLQueryItem(name: "checkin", value: f.when.startsOn), URLQueryItem(name: "checkout", value: f.when.endsOn)] }
        parts.queryItems = q
        return parts.url!
    }

    // Plan answers are saved per question (dates, place, pass), so a question asked before shows instantly.
    private static func get<T: Decodable>(_ path: String, _ items: [URLQueryItem], as: T.Type, force: Bool = false) async throws -> T {
        try await NativeAPI.get(path, items, as: T.self, saveAs: SavedCopy.key("plan" + path.replacingOccurrences(of: "/", with: "_"), items), force: force)
    }
}

struct PlanView: View {
    @State private var store = PlanStore()
    @State private var crews = CrewsStore()
    @State private var path: [String] = []
    @State private var choosingPlace = false
    @State private var choosingDates = false
    @State private var stayURL: URL?
    @State private var tripMade: PlanStore.TripMade?
    @State private var startingTrip = false
    @State private var tripFailed = false
    @State private var tick = 0
    @State private var scrolled = false
    @Namespace private var zoom
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack(path: $path) {
            ScrollViewReader { proxy in
            ScrollView { VStack(spacing: 0) {
                TabTitle(title: "Plan a trip", scrolled: $scrolled) { EmptyView() }.readableColumn()
                VStack(alignment: .leading, spacing: 22) {
                    if !store.trips.isEmpty { yourTrips }
                    planner
                    results
                    if let g = store.guides { guides(g).id("guides") }
                }
                .padding(.bottom, 40)
                .readableColumn()
            } }
            #if DEBUG
            .task(id: store.guides == nil) {
                // Screenshots: SNOWWAY_SCROLL=guides scrolls to the guides once they load.
                guard store.guides != nil, let target = ProcessInfo.processInfo.environment["SNOWWAY_SCROLL"] else { return }
                try? await Task.sleep(for: .seconds(1))
                withAnimation { proxy.scrollTo(target, anchor: .center) } // guides, or ready (Get ready for the trip)
            }
            #endif
            }
            .background { SkyBackground(mood: .bluebird, height: 420).ignoresSafeArea() }
            .onReceive(NotificationCenter.default.publisher(for: .snowWayTabReselected)) { note in
                if note.object as? Int == AppShell.Tab.plan { path = [] } // tapping this tab again: back to its main screen
            }
            .onReceive(NotificationCenter.default.publisher(for: .snowWayTripsChanged)) { _ in
                store.madeHere = [:]
                Task { await reload(all: true) }
            }
            .onReceive(NotificationCenter.default.publisher(for: .snowWayPassChanged)) { _ in
                store.pass = .saved
                Task { await reload(all: false) }
            }
            .onReceive(NotificationCenter.default.publisher(for: .snowWayPlanPlace)) { _ in planPending() }
            .task { planPending() }
            .onReceive(NotificationCenter.default.publisher(for: .snowWayPlanCrew)) { note in
                guard let token = note.object as? String else { return }
                path = []
                store.crewToken = token
                Task { await reload(all: true) }
            }
            .tabTitleBar("Plan a trip", scrolled: scrolled)
            .navigationDestination(for: String.self) { slug in ResortDetailView(slug: slug).zoomDestination(slug, in: zoom) }
            .toolbarBackground(.hidden, for: .navigationBar)
            .refreshable { await reload(all: true, force: true) }
            .task { await reload(all: true) }
            #if DEBUG
            .task { // screenshots: SNOWWAY_DEMO_TRIP=1 starts a trip at the top pick
                guard ProcessInfo.processInfo.environment["SNOWWAY_DEMO_TRIP"] != nil else { return }
                try? await Task.sleep(for: .seconds(4))
                if let pick = store.feed?.picks.first, let made = await store.startTrip(pick) { tripMade = made }
            }
            #endif
            .onAppear { Analytics.screen("plan") }
            #if DEBUG
            .task { // screenshots: SNOWWAY_PLAN_WHERE=Vail picks that place, or "" for a first visit (nothing picked yet)
                if let place = ProcessInfo.processInfo.environment["SNOWWAY_PLAN_WHERE"] { store.place = place; store.browsingSnow = false; await reload(all: false) }
            }
            .task { // screenshots: SNOWWAY_PLAN_WHEN=next-weekend picks those dates
                if let key = ProcessInfo.processInfo.environment["SNOWWAY_PLAN_WHEN"] { store.whenKey = key; await reload(all: false) }
            }
            .task { // screenshots: SNOWWAY_SHEET=place or dates opens that picker
                try? await Task.sleep(for: .seconds(1.5))
                switch ProcessInfo.processInfo.environment["SNOWWAY_SHEET"] {
                case "place": choosingPlace = true
                case "dates": choosingDates = true
                default: break
                }
            }
            #endif
            .sheet(isPresented: $choosingPlace) { PlacePicker(places: store.places, groups: store.placeResorts, current: store.place) { picked in
                store.place = picked
                if picked.isEmpty { store.browsingSnow = true } // "Anywhere": the best snow
                change()
            } }
            .sheet(isPresented: $choosingDates) {
                DatesPicker(maxDays: store.feed?.maxDays ?? 14, current: store.feed?.when, options: store.feed?.dateOptions ?? []) { option in
                    store.custom = nil
                    store.whenKey = option.key
                    change()
                } pick: { from, to in
                    store.custom = (from, to)
                    store.whenKey = nil
                    change()
                }
            }
            .sheet(item: $stayURL) { url in SafariSheet(url: url).ignoresSafeArea() }
            .sheet(item: $tripMade) { made in TripReadyView(made: made) { tripMade = nil } }
            .alert("That didn't go through", isPresented: $tripFailed) { Button("OK", role: .cancel) {} } message: {
                Text("Check your connection and try again.")
            }
            .sensoryFeedback(.selection, trigger: tick)
        }
        .tint(.white)
    }

    private func reload(all: Bool, force: Bool = false) async {
        if all {
            await crews.load()
            if let t = store.crewToken, !crews.crews.contains(where: { $0.token == t }),
               !store.madeHere.keys.contains(where: { $0.hasPrefix(t + "|") }) { store.crewToken = nil } // keep a crew just made here
        }
        await store.load(force: force)
        if all { await store.loadExtras(crewTokens: crews.crews.map(\.token)) }
    }

    private func change() {
        tick += 1
        Analytics.capture("plan_changed", ["when": store.custom != nil ? "custom" : (store.whenKey ?? "default"),
                                           "where_set": !store.place.isEmpty, "crew": store.crewToken != nil])
        Task { await reload(all: false) }
    }

    // MARK: Your trips

    private var yourTrips: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Your trips").padding(.horizontal)
            ForEach(store.trips) { trip in
                Button { AppShell.openTrip(trip.token) } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "figure.skiing.downhill").font(.title2).foregroundStyle(Brand.snow)
                            .frame(width: 44, height: 44).background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(trip.resort), \(trip.dates)").font(.body.weight(.bold)).foregroundStyle(.white)
                            Text("\(trip.countdown) · \(trip.members <= 1 ? "just you so far" : "\(trip.going) of \(trip.members) in")").font(.subheadline).foregroundStyle(Brand.label)
                            if !trip.waiting.isEmpty {
                                Text("Next: get \(trip.waiting.formatted(.list(type: .and))) in").font(.subheadline.weight(.semibold)).foregroundStyle(Brand.amber)
                            }
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").foregroundStyle(Brand.muted)
                    }
                    .padding(14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .glassCard(20)
                .padding(.horizontal)
                .accessibilityHint("Opens the trip page")
            }
        }
    }

    // MARK: The planner

    // Three rows you can tap: When, Where, Who. Most people never change them, so they read as the question the
    // picks below answer; each row opens its choices.
    // One slim bar, three parts side by side (the rows come back at the biggest text sizes, where they'd squeeze).
    private var planner: some View {
        VStack(alignment: .leading, spacing: 10) {
            Group {
                if typeSize.isAccessibilitySize {
                    VStack(spacing: 0) {
                        whenToken(compact: false)
                        Divider().overlay(.white.opacity(0.12)).padding(.leading, 56)
                        whereToken(compact: false)
                        Divider().overlay(.white.opacity(0.12)).padding(.leading, 56)
                        whoToken(compact: false)
                    }
                } else {
                    HStack(spacing: 0) {
                        whenToken(compact: true)
                        Divider().overlay(.white.opacity(0.14)).padding(.vertical, 12)
                        whereToken(compact: true)
                        Divider().overlay(.white.opacity(0.14)).padding(.vertical, 12)
                        whoToken(compact: true)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            .glassCard(22)
            .padding(.horizontal)
            if store.feed?.whereMissed == true {
                Text("We couldn't find \"\(store.place)\". Showing the best picks anywhere.").font(.footnote).foregroundStyle(Brand.amber)
                    .padding(.horizontal)
            }
        }
    }

    private var whenText: String {
        guard let w = store.feed?.when else { return "This weekend" }
        if w.key == "custom" { return dateRange(w) }
        return w.label
    }

    private func whenToken(compact: Bool) -> some View {
        Button { choosingDates = true } label: {
            if compact { PlannerChip(label: "When", value: whenText) } else { PlannerRow(label: "When", value: whenText, symbol: "calendar") }
        }
            .buttonStyle(.plain)
            .accessibilityLabel("When: \(whenText)")
            .accessibilityHint("Pick a weekend or your own dates")
    }

    // "Plan a trip here" on a resort: that resort, then straight to the dates. Its "Start this trip" makes the trip
    // for the crew picked here (or a new crew for "just me").
    private func planPending() {
        guard let name = AppShell.pendingPlanPlace else { return }
        AppShell.pendingPlanPlace = nil
        path = []
        store.place = name
        Analytics.capture("plan_trip_here", ["resort": name])
        Task { await reload(all: false) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { choosingDates = true }
    }

    private var whereText: String {
        if store.asking { return "Pick one" }
        return store.place.isEmpty || store.feed?.whereMissed == true ? "Anywhere" : store.place
    }

    private func whereToken(compact: Bool) -> some View {
        Button { choosingPlace = true } label: {
            if compact { PlannerChip(label: "Where", value: whereText) } else { PlannerRow(label: "Where", value: whereText, symbol: "mappin.and.ellipse") }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Where: \(store.place.isEmpty ? "anywhere" : store.place)")
        .accessibilityHint("Pick a resort or a state")
    }

    private var whoText: String {
        if let t = store.crewToken, let crew = crews.crews.first(where: { $0.token == t }) {
            return "\(crew.name) (\(crew.members.count) \(crew.members.count == 1 ? "person" : "people"))"
        }
        return store.pass == .all ? "Just me, any mountain" : "Just me, on \(store.pass.label)"
    }

    // The short form for the slim bar.
    private var whoShort: String {
        if let t = store.crewToken, let crew = crews.crews.first(where: { $0.token == t }) { return crew.name }
        return store.pass == .all ? "Just me" : "Me, \(store.pass.label)"
    }

    private func whoToken(compact: Bool) -> some View {
        Menu {
            Section("Just me, on my pass") {
                ForEach(PassChoice.allCases) { choice in
                    Button {
                        store.crewToken = nil
                        store.pass = choice
                        change()
                    } label: {
                        Label(choice == .all ? "Every mountain (no pass)" : choice.label,
                              systemImage: store.crewToken == nil && store.pass == choice ? "checkmark" : "")
                    }
                }
            }
            if !crews.crews.isEmpty {
                Section("A crew (everyone's passes)") {
                    ForEach(crews.crews) { crew in
                        Button {
                            store.crewToken = crew.token
                            change()
                        } label: {
                            Label("\(crew.name) (\(crew.members.count))", systemImage: store.crewToken == crew.token ? "checkmark" : "person.3.fill")
                        }
                    }
                }
            }
        } label: {
            if compact { PlannerChip(label: "Who", value: whoShort) } else { PlannerRow(label: "Who", value: whoText, symbol: "person.2.fill") }
        }
        .accessibilityLabel("Who's going: \(whoText)")
        .accessibilityHint("Just you on a pass, or one of your crews")
    }

    // MARK: Results

    @ViewBuilder private var results: some View {
        switch store.phase {
        case .loading:
            VStack(spacing: 12) {
                LoadingBlock(height: 220, radius: 26)
                LoadingRows(count: 3)
            }
            .padding(.horizontal)
        case .failed:
            WaitingForConnection(what: "the planner", rows: 4) { await reload(all: true) }
        case .loaded:
            if let f = store.feed {
                if store.asking {
                    whereFirst(f)
                    getReady(f).id("ready")
                } else if let top = f.picks.first {
                    topPick(top, f)
                    let rest = Array(f.picks.dropFirst())
                    if !rest.isEmpty { others(rest, f) }
                    Text(footnote(f)).font(.footnote).foregroundStyle(Brand.muted).padding(.horizontal)
                } else {
                    ContentUnavailableView {
                        Label("Nothing to rank yet", systemImage: "calendar.badge.exclamationmark")
                    } description: {
                        Text("No resorts to rank for those dates yet. Try another weekend or another pass.")
                    }
                }
            }
        }
    }

    private func topPick(_ pick: PlanFeed.Pick, _ f: PlanFeed) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Button { path.append(pick.slug) } label: {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(pick.yourPick ? "Your trip" : "Best pick").font(.caption.weight(.heavy)).textCase(.uppercase)
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(.white, in: Capsule()).foregroundStyle(Brand.ink)
                        Spacer()
                        Text(dateRange(f.when)).font(.caption.weight(.bold)).foregroundStyle(Brand.label)
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Brand.label)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(pick.name).font(.title.weight(.bold)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.7)
                            .multilineTextAlignment(.leading)
                        Text(pick.region).font(.subheadline).foregroundStyle(Brand.label).multilineTextAlignment(.leading)
                    }
                    // Planning facts, not powder numbers (Justin 12/20: the Plan tab looked too much like Powder).
                    FlowLayout(spacing: 8, lineSpacing: 8) {
                        ForEach(facts(pick), id: \.1) { symbol, text in
                            Label(text, systemImage: symbol).font(.footnote.weight(.semibold)).foregroundStyle(.white)
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(.white.opacity(0.12), in: Capsule())
                        }
                    }
                    Text(pick.yourPick ? snowLine(pick, f) : reason(f)).font(.footnote).foregroundStyle(Brand.label).multilineTextAlignment(.leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(pick.yourPick ? "Your trip" : "Best pick") for \(dateRange(f.when)): \(pick.name), \(pick.region). \(facts(pick).map(\.1).joined(separator: ". ")). \(pick.yourPick ? snowLine(pick, f) : reason(f))")
            .accessibilityHint("Shows the resort")
            .accessibilityAddTraits(.isButton)

            if let existing = store.existingTrip(pick) {
                // Already made for this crew, resort and dates: open it instead of making a copy.
                Button { AppShell.openTrip(existing) } label: { Label("Open the trip", systemImage: "figure.skiing.downhill") }
                    .buttonStyle(PrimaryButtonStyle())
            } else {
            Button {
                Analytics.capture("start_trip_tapped", ["resort": pick.slug, "crew": store.crewToken != nil])
                startingTrip = true
                Task {
                    if let made = await store.startTrip(pick) { tripMade = made } else { tripFailed = true }
                    startingTrip = false
                }
            } label: {
                HStack(spacing: 8) {
                    if startingTrip { ProgressView().tint(Brand.ink) }
                    Label(store.crewToken == nil ? "Start this trip" : "Send to the crew", systemImage: "paperplane.fill")
                }
            }
            .disabled(startingTrip)
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityHint("Makes a trip page you can share")
            }
            planTheTrip(pick).id("checklist")
        }
        .padding(20)
        .background {
            SkyBackground(mood: .bluebird, height: 300)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.14)))
        .shadow(color: .black.opacity(0.4), radius: 24, y: 12)
        .zoomSource(pick.slug, in: zoom, radius: 28)
        .padding(.horizontal)
    }

    private func others(_ rest: [PlanFeed.Pick], _ f: PlanFeed) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(f.picks.first?.yourPick == true ? "Nearby, ranked by snow" : "Also great").padding(.horizontal)
            LazyVStack(spacing: 0) {
                ForEach(Array(rest.enumerated()), id: \.element.id) { index, pick in
                    NavigationLink(value: pick.slug) {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pick.name).font(.body.weight(.semibold)).foregroundStyle(.white)
                                    .lineLimit(typeSize.isAccessibilitySize ? 3 : 1)
                                Text([pick.region, pick.coverage].compactMap { $0 }.joined(separator: " · "))
                                    .font(.footnote).foregroundStyle(Brand.muted).lineLimit(typeSize.isAccessibilitySize ? 3 : 1)
                            }
                            Spacer(minLength: 8)
                            if let code = pick.airport {
                                Label(code, systemImage: "airplane").font(.footnote.weight(.semibold)).foregroundStyle(Brand.label)
                            }
                        }
                        .padding(.horizontal, 16).padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .zoomSource(pick.slug, in: zoom)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(pick.name), \(pick.region).\(pick.coverage.map { " \($0)." } ?? "")\(pick.airport.map { " Fly into \($0)." } ?? "")")
                    .accessibilityAddTraits(.isButton)
                    if index < rest.count - 1 { Divider().overlay(.white.opacity(0.1)).padding(.leading, 16) }
                }
            }
            .glassCard(22)
            .padding(.horizontal)
        }
    }

    // MARK: Where are you headed?

    // No place picked yet: ask, with search and the resorts closest to you. Going wherever the snow is best is the
    // second choice, one tap away.
    private func whereFirst(_ f: PlanFeed) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Where are you headed?").font(.title2.weight(.bold)).foregroundStyle(.white)
                Text("Pick the mountain and we'll line up the rest: flights, lift tickets, where to stay and what to pack.")
                    .font(.subheadline).foregroundStyle(Brand.label)
            }
            Button {
                Analytics.capture("plan_where_search_tapped")
                choosingPlace = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                    Text("Search resorts or states")
                    Spacer()
                }
                .font(.body.weight(.semibold)).foregroundStyle(Brand.ink)
                .padding(.horizontal, 16).padding(.vertical, 14)
                .background(.white, in: Capsule())
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Search resorts or states")
            if let near = f.nearby, !near.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Close to you").font(.caption.weight(.heavy)).textCase(.uppercase).foregroundStyle(Brand.label)
                        .padding(.bottom, 6)
                    ForEach(Array(near.enumerated()), id: \.element.id) { index, r in
                        Button {
                            Analytics.capture("plan_where_nearby_tapped", ["resort": r.slug])
                            store.place = r.name
                            change()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "mountain.2.fill").frame(width: 22).foregroundStyle(Brand.label)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(r.name).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                                    Text(r.region).font(.caption).foregroundStyle(Brand.muted)
                                }
                                Spacer()
                                Text("\(r.miles) mi").font(.footnote.weight(.semibold)).foregroundStyle(Brand.label)
                                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(Brand.muted)
                            }
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(r.name), \(r.region), \(r.miles) miles away")
                        if index < near.count - 1 { Divider().overlay(.white.opacity(0.1)) }
                    }
                }
            }
            Divider().overlay(.white.opacity(0.14))
            Button {
                Analytics.capture("plan_snow_browse_tapped")
                tick += 1
                withAnimation(.snappy) { store.browsingSnow = true }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "snowflake").frame(width: 22)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Not sure yet? Go where the snow is").font(.subheadline.weight(.semibold))
                        Text("The best snow for \(dateRange(f.when)), ranked").font(.caption).foregroundStyle(Brand.muted)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(Brand.muted)
                }
                .foregroundStyle(.white)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .background {
            SkyBackground(mood: .bluebird, height: 300)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.14)))
        .shadow(color: .black.opacity(0.4), radius: 24, y: 12)
        .padding(.horizontal)
    }

    private func gearPath(_ f: PlanFeed?) -> String { f?.gearPath ?? "/guides/best-heated-socks" }

    // Useful before you've picked a place: three tiles to the guides that pack the trip (the gear guide carries the
    // Amazon links, with reviewers' reasons). Quiet, like the rest of the page.
    private func getReady(_ f: PlanFeed) -> some View {
        let tiles: [(String, String, String, String)] = [ // symbol, title, path, analytics key
            ("star.fill", "Gear reviewers like", gearPath(f), "gear"),
            ("suitcase.fill", "Packing list", "/guides/ski-trip-packing-list", "packing_list"),
            ("snowflake", "What to wear", "/guides/what-to-wear-skiing", "what_to_wear"),
        ]
        return VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Get ready for the trip").padding(.horizontal)
            HStack(spacing: 10) {
                ForEach(tiles, id: \.3) { t in
                    Button {
                        Analytics.capture("plan_link_tapped", ["from": "plan_get_ready", "link": t.3])
                        AppShell.openWeb(t.2)
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: t.0).font(.title3).foregroundStyle(.white)
                            Text(t.1).font(.subheadline.weight(.bold)).foregroundStyle(.white).multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 84, alignment: .topLeading)
                        .padding(12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .glassCard(18)
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: Guides

    private func guides(_ g: GuideList) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Trip planning guides").padding(.horizontal)
            LazyVGrid(columns: typeSize.isAccessibilitySize ? [GridItem(.flexible())] : [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(g.starters) { s in
                    Button { AppShell.openWeb(s.path) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Image(systemName: s.symbol).font(.title2).foregroundStyle(.white)
                            Text(s.title).font(.subheadline.weight(.bold)).foregroundStyle(.white).multilineTextAlignment(.leading)
                            Text(s.blurb).font(.caption).foregroundStyle(Brand.label).multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
                        .padding(14)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .glassCard(20)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal)
            VStack(spacing: 0) {
                ForEach(Array(g.topics.enumerated()), id: \.element.id) { index, t in
                    Button { AppShell.openWeb(t.path) } label: {
                        HStack {
                            Text(t.name).font(.body.weight(.semibold)).foregroundStyle(.white)
                            Spacer()
                            Text("\(t.count)").font(.subheadline).foregroundStyle(Brand.muted)
                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Brand.muted)
                        }
                        .padding(.horizontal, 16).padding(.vertical, 14)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(t.name), \(t.count) guides")
                    if index < g.topics.count - 1 { Divider().overlay(.white.opacity(0.1)).padding(.leading, 16) }
                }
            }
            .glassCard(22)
            .padding(.horizontal)
        }
    }

    // MARK: Words and numbers

    private func dateRange(_ o: PlanFeed.DateOption) -> String {
        let a = o.start.formatted(.dateTime.month(.abbreviated).day())
        if o.startsOn == o.endsOn { return a }
        let sameMonth = Calendar.current.isDate(o.start, equalTo: o.end, toGranularity: .month)
        return "\(a) to \(sameMonth ? o.end.formatted(.dateTime.day()) : o.end.formatted(.dateTime.month(.abbreviated).day()))"
    }

    // (SF Symbol, text) chips: getting there, pass, opening, what a day costs.
    private func facts(_ p: PlanFeed.Pick) -> [(String, String)] {
        var list: [(String, String)] = []
        if let code = p.airport { list.append(("airplane", p.airportName.map { "Fly \(code), \($0)" } ?? "Fly \(code)")) }
        if let c = p.coverage { list.append(("ticket", c)) }
        if let o = p.opening { list.append(("calendar", o)) }
        return list
    }

    // Your own pick: the snow is one plain line on the card, not the headline.
    private func snowLine(_ p: PlanFeed.Pick, _ f: PlanFeed) -> String {
        guard let v = p.value else { return "Snow forecast: we'll show it here 14 days before your trip." }
        if f.forecast { return v > 0 ? "Snow forecast for your dates: \(v)″ of new snow." : "No new snow in the forecast for your dates yet." }
        return "In \(f.month), \(v)% of days here get 1″ or more of new snow."
    }

    private func reason(_ f: PlanFeed) -> String {
        f.forecast ? "Picked for the best snow on your dates." : "Picked for the best snow odds in \(f.month)."
    }

    // The trip checklist: the pages that book and pack the trip (lodging and gear links live on those pages).
    private func planTheTrip(_ pick: PlanFeed.Pick) -> some View {
        var rows: [(String, String, String?, String, String)] = [ // symbol, title, detail, path, analytics key
            ("bed.double.fill", "Places to stay and flights", store.feed.map { dateRange($0.when) },
             { let u = store.stayURL(pick); return u.path + (u.query.map { "?" + $0 } ?? "") }(), "stay")
        ]
        if let path = pick.liftTicketsPath { rows.append(("ticket.fill", "Lift ticket prices", pick.liftTicketLine, path, "lift_tickets")) }
        if let path = pick.stayPath { rows.append(("map.fill", "Best areas to stay", PlanRows.whereToStay, path, "where_to_stay")) }
        rows.append(("suitcase.fill", "Ski trip packing list", PlanRows.packing, "/guides/ski-trip-packing-list", "packing_list"))
        rows.append(("snowflake", "What to wear skiing", PlanRows.wear, "/guides/what-to-wear-skiing", "what_to_wear"))
        rows.append(("star.fill", "Gear reviewers like", PlanRows.gear, gearPath(store.feed), "gear"))
        return VStack(alignment: .leading, spacing: 0) {
            Text("Plan the trip").font(.caption.weight(.heavy)).textCase(.uppercase).foregroundStyle(Brand.label)
                .padding(.bottom, 6)
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                Button {
                    Analytics.capture(row.4 == "stay" ? "stay_tapped" : "plan_link_tapped",
                                      ["resort": pick.slug, "from": "plan", "link": row.4])
                    AppShell.openWeb(row.3)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: row.0).frame(width: 22).foregroundStyle(index == 0 ? .white : Brand.label)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(row.1).font(.subheadline.weight(index == 0 ? .bold : .semibold)).foregroundStyle(.white)
                            if let d = row.2 { Text(d).font(.caption).foregroundStyle(Brand.label) }
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(index == 0 ? .white : Brand.muted)
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, index == 0 ? 12 : 0)
                    .background(index == 0 ? .white.opacity(0.14) : .clear, in: RoundedRectangle(cornerRadius: 14))
                    .padding(.bottom, index == 0 ? 6 : 0)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if index > 0 && index < rows.count - 1 { Divider().overlay(.white.opacity(0.1)) }
            }
        }
    }

    private func footnote(_ f: PlanFeed) -> String {
        if f.forecast {
            return "Ranked by the snow forecast for \(dateRange(f.when))\(store.crewToken != nil ? ", resorts everyone's pass covers first" : "")."
        }
        return "Too far out for a forecast, so this ranks by how often it snows 1″ or more in \(f.month), measured at nearby snow stations. Your trip page switches to the live forecast 14 days before."
    }
}

// A choice chip: white when picked.
private struct PlacePicker: View {
    let places: [String]
    let groups: [PlanFeed.PlaceGroup]
    let current: String
    let pick: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    // Every resort, under its state (A to Z). Typing narrows it: a state that matches keeps all its resorts, and
    // otherwise only the resorts whose names match stay.
    private var shown: [PlanFeed.PlaceGroup] {
        let all = groups.isEmpty ? places.map { PlanFeed.PlaceGroup(state: $0, resorts: []) } : groups
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return all }
        return all.compactMap { g in
            if g.state.localizedCaseInsensitiveContains(q) { return g }
            let hits = g.resorts.filter { $0.name.localizedCaseInsensitiveContains(q) }
            return hits.isEmpty ? nil : PlanFeed.PlaceGroup(state: g.state, resorts: hits)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                List {
                    if query.isEmpty {
                        Button { choose("") } label: { row("Anywhere", detail: "Wherever the snow is best", symbol: "globe.americas.fill", on: current.isEmpty) }
                            .listRowBackground(Color.white.opacity(0.06))
                    }
                    ForEach(shown) { g in
                        Section {
                            Button { choose(g.state) } label: {
                                row("All of \(g.state)", detail: g.resorts.isEmpty ? nil : "\(g.resorts.count) resort\(g.resorts.count == 1 ? "" : "s")",
                                    symbol: "map", on: current == g.state)
                            }
                            ForEach(g.resorts) { r in
                                Button { choose(r.name) } label: { row(r.name, symbol: "mountain.2.fill", on: current == r.name) }
                            }
                        } header: {
                            Text(g.state).id(g.state)
                        }
                        .listRowBackground(Color.white.opacity(0.06))
                    }
                    if shown.isEmpty {
                        Text("No resort or state matches \"\(query)\".").foregroundStyle(Brand.muted)
                            .listRowBackground(Color.clear)
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Brand.ink)
                .task { // open on the place you picked last
                    guard !current.isEmpty, let g = groups.first(where: { $0.state == current || $0.resorts.contains { $0.name == current } }) else { return }
                    try? await Task.sleep(for: .milliseconds(150))
                    proxy.scrollTo(g.state, anchor: .top)
                }
            }
            .navigationTitle("Where")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search resorts or states")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }
        .tint(.white)
        .preferredColorScheme(.dark)
    }

    private func choose(_ value: String) {
        pick(value)
        dismiss()
    }

    private func row(_ title: String, detail: String? = nil, symbol: String, on: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).foregroundStyle(Brand.label).frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold)).foregroundStyle(.white)
                if let detail { Text(detail).font(.footnote).foregroundStyle(Brand.muted) }
            }
            Spacer()
            if on { Image(systemName: "checkmark").foregroundStyle(.white) }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

// Your own dates: from today, up to 14 days long.
// "When": one sheet with the quick picks on top (one tap and done) and your own dates below.
private struct DatesPicker: View {
    let maxDays: Int
    let current: PlanFeed.DateOption?
    let options: [PlanFeed.DateOption]
    let quick: (PlanFeed.DateOption) -> Void
    let pick: (Date, Date) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var from = Calendar.current.startOfDay(for: .now)
    @State private var to = Calendar.current.date(byAdding: .day, value: 2, to: Calendar.current.startOfDay(for: .now))!

    private var latestEnd: Date { Calendar.current.date(byAdding: .day, value: maxDays - 1, to: from)! }

    var body: some View {
        NavigationStack {
            Form {
                if !options.isEmpty {
                    Section {
                        ForEach(options) { o in
                            Button {
                                quick(o)
                                dismiss()
                            } label: {
                                HStack {
                                    Text(o.label).font(.body.weight(.semibold)).foregroundStyle(.white)
                                    Spacer()
                                    Text(range(o)).foregroundStyle(Brand.label)
                                    if current?.key == o.key { Image(systemName: "checkmark").foregroundStyle(.white).fontWeight(.bold) }
                                }
                                .contentShape(Rectangle())
                            }
                            .accessibilityAddTraits(current?.key == o.key ? .isSelected : [])
                        }
                    }
                }
                Section {
                    DatePicker("First day", selection: $from, in: Calendar.current.startOfDay(for: .now)..., displayedComponents: .date)
                    DatePicker("Last day", selection: $to, in: from...latestEnd, displayedComponents: .date)
                    Button("Use these dates") { pick(from, to); dismiss() }
                        .font(.body.weight(.semibold)).foregroundStyle(.white)
                } header: {
                    Text("Your own dates")
                } footer: {
                    Text("Trips can be up to \(maxDays) days. Inside the next 14 days we rank by the forecast; further out, by how often it snows.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Brand.ink)
            .navigationTitle("When are you going?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
            }
            .onChange(of: from) { _, f in
                if to < f { to = f }
                if to > latestEnd { to = latestEnd }
            }
            .onAppear {
                if let c = current, c.key == "custom" { from = c.start; to = c.end }
            }
        }
        .tint(.white)
        .preferredColorScheme(.dark)
        .presentationDetents([.medium, .large])
    }

    private func range(_ o: PlanFeed.DateOption) -> String {
        let a = o.start.formatted(.dateTime.month(.abbreviated).day())
        return Calendar.current.isDate(o.start, inSameDayAs: o.end) ? a : "\(a) to \(o.end.formatted(.dateTime.day()))"
    }
}

// One part of the slim planner bar: a small label with a down arrow, the choice under it.
private struct PlannerChip: View {
    let label: String
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 3) {
                Text(label).textCase(.uppercase)
                Image(systemName: "chevron.down").imageScale(.small)
            }
            .font(.caption2.weight(.bold)).foregroundStyle(Brand.label)
            Text(value).font(.subheadline.weight(.bold)).foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14).padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

// One row of the planner card: an icon, a small label, the choice, and a chevron.
private struct PlannerRow: View {
    let label: String
    let value: String
    let symbol: String
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol).font(.body.weight(.semibold)).foregroundStyle(Brand.snow).frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.caption.weight(.bold)).textCase(.uppercase).foregroundStyle(Brand.label)
                Text(value).font(.body.weight(.bold)).foregroundStyle(.white).lineLimit(4)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.up.chevron.down").font(.footnote.weight(.semibold)).foregroundStyle(Brand.muted)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }
}

// Lays words and pills out like text: left to right, wrapping to the next line when the row is full.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.reduce(0) { $0 + $1.height } + lineSpacing * CGFloat(max(rows.count - 1, 0))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            for i in row.items {
                let size = subviews[i].sizeThatFits(.init(width: bounds.width, height: nil))
                subviews[i].place(at: CGPoint(x: x, y: y + (row.height - size.height) / 2), proposal: .init(size))
                x += size.width + spacing
            }
            y += row.height + lineSpacing
        }
    }

    private struct Row { var items: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        for i in subviews.indices {
            let size = subviews[i].sizeThatFits(.init(width: width, height: nil))
            let extra = rows[rows.count - 1].items.isEmpty ? size.width : size.width + spacing
            if rows[rows.count - 1].width + extra > width, !rows[rows.count - 1].items.isEmpty {
                rows.append(Row())
            }
            let added = rows[rows.count - 1].items.isEmpty ? size.width : size.width + spacing
            rows[rows.count - 1].items.append(i)
            rows[rows.count - 1].width += added
            rows[rows.count - 1].height = max(rows[rows.count - 1].height, size.height)
        }
        return rows
    }
}

// The trip is made: share it to the group chat right away, or open its page.
struct TripReadyView: View {
    let made: PlanStore.TripMade
    let done: () -> Void
    @State private var name = ""
    @State private var sharing = false

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "figure.skiing.downhill").font(.system(size: 44)).foregroundStyle(.white)
                .padding(.top, 36)
            Text("\(made.resort ?? made.title) is on").font(.largeTitle.weight(.heavy)).multilineTextAlignment(.center)
                .lineLimit(3).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
            Text("\(made.crewName.map { $0 == made.title ? "" : "\($0) · " } ?? "")\(made.dates). Send it to the group chat so everyone can say they're in.")
                .font(.title3).foregroundStyle(Brand.label).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if made.askName == true { NameField(name: $name) }
            Button { share() } label: {
                HStack(spacing: 8) {
                    if sharing { ProgressView().tint(Brand.ink) }
                    Label("Share to group chat", systemImage: "message.fill")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(sharing)
            Button("Open the trip page") {
                done()
                AppShell.openTrip(made.token)
            }
            .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background { SkyBackground(mood: .snowing, height: 420).ignoresSafeArea() }
        .presentationDetents([.fraction(made.askName == true ? 0.75 : 0.6), .large])
        .sensoryFeedback(.success, trigger: made.token)
        .preferredColorScheme(.dark)
        .tint(.white)
    }

    // A name typed: save it first, so the invite says who's asking ("Alex wants to ski Vail"). Then the share sheet.
    private func share() {
        Analytics.capture("trip_share_tapped", ["from": "trip_ready"])
        let url = URL(string: made.shareUrl) ?? URL(string: "https://snowway.app/trip/\(made.token)")!
        let typed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard made.askName == true, !typed.isEmpty else {
            ShareSheet.present(url: url, text: made.shareText, event: "trip_share_sent", from: "trip_ready")
            return
        }
        sharing = true
        Task {
            let text = await TripStore.saveName(typed, trip: made.token) ?? made.shareText
            sharing = false
            ShareSheet.present(url: url, text: text, event: "trip_share_sent", from: "trip_ready")
        }
    }
}
