import CoreLocation
import SwiftUI

// Near me, never empty. Before you share your location it guesses roughly where you are from the phone's time zone
// and shows the closest mountains to that city. With your location: resorts within 300 miles ranked by snow, or,
// if you live far from the mountains (most people do), the closest mountains at any distance.
@MainActor @Observable
final class NearMeStore: NSObject, CLLocationManagerDelegate {
    enum Phase: Equatable { case loading, loaded, failed }
    enum Source: Equatable { case guess(String), located, denied, chosen(String) }

    // A place you picked (a ski town or a resort) instead of where the phone is. Saved on this phone.
    struct Home: Codable, Equatable { let name: String; let lat: Double; let lng: Double }
    static let homeKey = "snowway.nearHome"
    private(set) var home: Home? = {
        guard let data = UserDefaults.standard.data(forKey: homeKey) else { return nil }
        return try? JSONDecoder().decode(Home.self, from: data)
    }()

    var phase: Phase = .loading
    var source: Source = .guess("")
    var farAway = false // nothing within 300 miles: the list is the closest mountains, nearest first
    var rows: [PowderRow] = []
    var updatedAt: Date?
    // The resort at the place you picked (within 10 miles of it), shown first. Only for a picked place.
    var pinned: PowderRow? {
        guard home != nil, case .chosen = source else { return nil }
        return rows.filter { ($0.miles ?? 99) <= 10 }.min { ($0.miles ?? 99) < ($1.miles ?? 99) }
    }
    private let manager = CLLocationManager()
    private var spot: CLLocationCoordinate2D?

    // The last list and how it was found, on screen before the first frame.
    private struct Snapshot: Codable { let rows: [PowderRow]; let far: Bool; let place: String; let located: Bool; var pass: String? = nil }
    private static var passKey: String { PassChoice.saved.rawValue }

    override init() {
        super.init()
        // Only a list made for the pass you have now (a list for another pass would flash the wrong resorts).
        if let saved = SavedCopy.read(Snapshot.self, "near-last"), saved.pass == Self.passKey {
            rows = saved.rows
            farAway = saved.far
            source = home.map { .chosen($0.name) } ?? (saved.located ? .located : .guess(saved.place))
            phase = .loaded
        }
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer // a city is plenty; the spot never leaves the phone except as a search
    }

    var canAsk: Bool { manager.authorizationStatus == .notDetermined }
    var locationOff: Bool { [.denied, .restricted].contains(manager.authorizationStatus) }

    func start() {
        if let home { Task { await load(CLLocationCoordinate2D(latitude: home.lat, longitude: home.lng), source: .chosen(home.name)) }; return }
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            if spot == nil { manager.requestLocation() }
            if rows.isEmpty { Task { await loadGuess() } } // something to look at while the phone finds you
        default:
            Task { await loadGuess() } // refreshes the saved list quietly
        }
    }

    func ask() { manager.requestWhenInUseAuthorization() }

    // Pick a place (nil: back to where the phone is).
    func choose(_ place: Home?) {
        home = place
        if let place, let data = try? JSONEncoder().encode(place) { UserDefaults.standard.set(data, forKey: Self.homeKey) }
        else { UserDefaults.standard.removeObject(forKey: Self.homeKey) }
        rows = []
        spot = nil
        phase = .loading
        if place == nil, canAsk { ask() }
        start()
    }

    func refresh() async {
        if let home { await load(CLLocationCoordinate2D(latitude: home.lat, longitude: home.lng), source: .chosen(home.name)) }
        else if let spot { await load(spot, source: .located) } else { await loadGuess() }
    }

    private func loadGuess() async {
        let guess = TimeZoneCity.guess()
        guard spot == nil, home == nil else { return }
        await load(guess.coordinate, source: locationOff ? .denied : .guess(guess.name))
    }

    private func load(_ c: CLLocationCoordinate2D, source: Source) async {
        if rows.isEmpty { phase = .loading }
        do {
            let choice = PassChoice.saved
            let pass = choice.apiValue
            var feed = try await NativeAPI.powder(pass: pass, near: (c.latitude, c.longitude), limit: 30)
            var far = false
            if feed.resorts.count < 4 {
                feed = try await NativeAPI.powder(pass: pass, near: (c.latitude, c.longitude), nearest: true, limit: 15)
                far = true
            }
            guard source == .located || spot == nil else { return } // a real location already won
            if home != nil, case .chosen = source {} else if home != nil { return } // a picked place wins
            rows = feed.resorts
            farAway = far
            self.source = source
            let place: String = switch source { case .guess(let city), .chosen(let city): city; default: "your area" }
            if let data = try? JSONEncoder().encode(Snapshot(rows: rows, far: far, place: place, located: source == .located, pass: choice.rawValue)) {
                SavedCopy.write(data, as: "near-last")
            }
            SeenRows.remember(rows)
            updatedAt = NativeAPI.parseStamp(feed.updatedAt)
            phase = .loaded
        } catch is CancellationError {
        } catch {
            if rows.isEmpty { phase = .failed }
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            guard self.home == nil else { return }
            if status == .authorizedWhenInUse || status == .authorizedAlways { manager.requestLocation() }
            else if status == .denied || status == .restricted, self.spot == nil { await self.loadGuess() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let c = locations.last?.coordinate else { return }
        Task { @MainActor in
            guard self.home == nil else { return }
            self.spot = c
            await self.load(c, source: .located)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in if self.rows.isEmpty { await self.loadGuess() } }
    }
}

// A rough "where are you" without asking: the city the phone's time zone is named for.
enum TimeZoneCity {
    struct City { let name: String; let coordinate: CLLocationCoordinate2D }
    private static let cities: [String: (String, Double, Double)] = [
        "America/Los_Angeles": ("Los Angeles", 34.05, -118.24), "America/Vancouver": ("Vancouver", 49.28, -123.12),
        "America/Denver": ("Denver", 39.74, -104.99), "America/Boise": ("Boise", 43.62, -116.20),
        "America/Phoenix": ("Phoenix", 33.45, -112.07), "America/Edmonton": ("Calgary", 51.05, -114.07),
        "America/Chicago": ("Chicago", 41.88, -87.63), "America/Winnipeg": ("Winnipeg", 49.90, -97.14),
        "America/Detroit": ("Detroit", 42.33, -83.05), "America/Indiana/Indianapolis": ("Indianapolis", 39.77, -86.16),
        "America/New_York": ("New York", 40.71, -74.01), "America/Toronto": ("Toronto", 43.65, -79.38),
        "America/Halifax": ("Halifax", 44.65, -63.57), "America/Anchorage": ("Anchorage", 61.22, -149.90),
        "Pacific/Honolulu": ("Honolulu", 21.31, -157.86), "America/Mexico_City": ("Mexico City", 19.43, -99.13),
        "America/Santiago": ("Santiago", -33.45, -70.67), "America/Argentina/Buenos_Aires": ("Buenos Aires", -34.60, -58.38),
        "Europe/London": ("London", 51.51, -0.13), "Europe/Paris": ("Paris", 48.86, 2.35), "Europe/Zurich": ("Zurich", 47.37, 8.54),
        "Europe/Berlin": ("Berlin", 52.52, 13.40), "Europe/Vienna": ("Vienna", 48.21, 16.37), "Europe/Rome": ("Rome", 41.90, 12.50),
        "Europe/Madrid": ("Madrid", 40.42, -3.70), "Europe/Amsterdam": ("Amsterdam", 52.37, 4.90), "Europe/Oslo": ("Oslo", 59.91, 10.75),
        "Europe/Stockholm": ("Stockholm", 59.33, 18.07), "Asia/Tokyo": ("Tokyo", 35.68, 139.69), "Asia/Seoul": ("Seoul", 37.57, 126.98),
        "Australia/Sydney": ("Sydney", -33.87, 151.21), "Australia/Melbourne": ("Melbourne", -37.81, 144.96),
        "Pacific/Auckland": ("Auckland", -36.85, 174.76),
    ]

    static func guess(_ zone: TimeZone = .current) -> City {
        if let (name, lat, lng) = cities[zone.identifier] {
            return City(name: name, coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lng))
        }
        // A US zone we don't list: place it by its offset across the country (most SnowWay users). Anywhere else: the Rockies.
        let hours = Double(zone.secondsFromGMT()) / 3600
        if zone.identifier.hasPrefix("America/"), (-10...(-4)).contains(hours) {
            let name = zone.identifier.split(separator: "/").last.map { $0.replacingOccurrences(of: "_", with: " ") } ?? "you"
            return City(name: name, coordinate: CLLocationCoordinate2D(latitude: 40, longitude: -75 - (-5 - hours) * 15))
        }
        return City(name: "the Rockies", coordinate: CLLocationCoordinate2D(latitude: 39.74, longitude: -104.99))
    }
}

struct NearMeView: View {
    @State private var store = NearMeStore()
    @State private var router = NativeRouter.shared
    @State private var picking = false
    @State private var scrolled = false
    @State private var selected: String? // iPad: the resort on the right
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Namespace private var zoom

    // iPad: the list on the left and the chosen resort on the right. iPhone: one screen at a time.
    var body: some View {
        if sizeClass == .regular {
            NavigationSplitView(columnVisibility: .constant(.all)) {
                list.navigationSplitViewColumnWidth(min: 420, ideal: 440, max: 480)
            } detail: {
                NavigationStack {
                    if let slug = selected ?? store.rows.first?.slug { ResortDetailView(slug: slug).id(slug) }
                    else { ContentUnavailableView("Pick a resort", systemImage: "location", description: Text("Its forecast shows here.")) }
                }
                .environment(\.horizontalSizeClass, .compact)
            }
            .navigationSplitViewStyle(.balanced)
        } else {
            list
        }
    }

    private var list: some View {
        NavigationStack(path: $router.nearPath) {
            ScrollViewReader { proxy in
            ScrollView { VStack(spacing: 0) {
                TabTitle(title: "Near me", scrolled: $scrolled) { placeButton }.readableColumn().id("top") // tapping the tab again scrolls here
                VStack(alignment: .leading, spacing: 14) {
                    switch store.phase {
                    case .loading:
                        LoadingRows(count: 7).padding(.horizontal).padding(.top, 8)
                    case .failed:
                        WaitingForConnection(what: "nearby resorts", rows: 6) { await store.refresh() }.padding(.top, 8)
                    case .loaded:
                        locationCard
                        heading
                        rows
                    }
                }
                .padding(.bottom, 24)
                .readableColumn()
            } }
            .onReceive(NotificationCenter.default.publisher(for: .snowWayTabReselected)) { note in
                guard note.object as? Int == 1 else { return }
                if router.nearPath.isEmpty && (note.userInfo?["wasDeep"] as? Bool) != true {
                    withAnimation(.snappy) { proxy.scrollTo("top", anchor: .top) }
                } else {
                    router.nearPath = []
                }
            }
            }
            .background(Brand.ink)
            .tabTitleBar("Near me", scrolled: scrolled)
            .navigationSplitViewColumnWidth(440) // iPad: the list column (no effect on iPhone)
            .toolbar(removing: .sidebarToggle)
            .navigationDestination(for: String.self) { slug in ResortDetailView(slug: slug).zoomDestination(slug, in: zoom) }
            .refreshable { await store.refresh() }
            .onAppear { store.start(); Analytics.screen("near_me") }
            .onReceive(NotificationCenter.default.publisher(for: .snowWayPassChanged)) { _ in Task { await store.refresh() } }
            .animation(.snappy, value: store.source)
            .sheet(isPresented: $picking) {
                NearPlacePicker(current: store.home) { store.choose($0) }
            }
        }
        .tint(.white)
    }

    // Where the list is measured from, and the way to change it (live far from snow? pick Vail or Denver).
    private var placeButton: some View {
        let (symbol, name): (String, String) = switch store.source {
        case .located: ("location.fill", "My location")
        case .chosen(let n): ("mappin.circle.fill", n)
        case .guess(let city): ("location", city.isEmpty ? "Your area" : "Near \(city)")
        case .denied: ("location.slash", "Your area")
        }
        return Button { picking = true } label: {
            HStack(spacing: 6) {
                Image(systemName: symbol).foregroundStyle(Brand.snow)
                Text(name).foregroundStyle(.white).lineLimit(1)
                Image(systemName: "chevron.down").font(.caption2.weight(.bold)).foregroundStyle(Brand.label)
            }
            .headerPill()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Showing mountains near \(name)")
        .accessibilityHint("Pick your location, a ski town or a resort")
    }

    // Before we know where you are: a short, friendly ask. Location off: how to turn it on. Located or picked: nothing.
    @ViewBuilder private var locationCard: some View {
        if store.source != .located, store.home == nil {
            HStack(spacing: 14) {
                Image(systemName: store.locationOff ? "location.slash.fill" : "location.fill")
                    .font(.title3).foregroundStyle(.white)
                    .frame(width: 44, height: 44).background(.white.opacity(0.1), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.locationOff ? "Location is off" : "Exact drive distances")
                        .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                    Text(store.locationOff ? "Turn it on in Settings for exact drive distances." : "Used only to find the mountains near you.")
                        .font(.footnote).foregroundStyle(Brand.label)
                }
                Spacer(minLength: 8)
                Button(store.locationOff ? "Settings" : "Continue") { // 5.1.1(iv): not "Allow", which reads as the system prompt
                    if store.locationOff {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    } else {
                        store.ask()
                    }
                }
                .buttonStyle(PrimaryButtonStyle(compact: true))
                .fixedSize()
                .accessibilityHint(store.locationOff ? "Opens Settings" : "Uses your location for the closest mountains")
            }
            .padding(14)
            .glassCard(20)
            .padding(.horizontal)
            .padding(.top, 4)
        }
    }

    private var heading: some View {
        let place: String = switch store.source {
        case .located: "you"
        case .guess(let city), .chosen(let city): city
        case .denied: "your area"
        }
        let title = store.farAway ? "The closest mountains to \(place)" : (store.source == .located ? "Within 300 miles, most snow first" : "Near \(place), most snow first")
        return VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.title3.weight(.bold)).foregroundStyle(.white)
            if store.farAway {
                Text(store.home == nil ? "Nearest first. Far from the snow? Tap My location to pick a ski town." : "Nearest first, with this week's snow.")
                    .font(.footnote).foregroundStyle(Brand.label)
            }
        }
        .padding(.horizontal)
        .padding(.top, 6)
    }

    @ViewBuilder private var rows: some View {
        let maxDay = store.rows.compactMap { $0.dailyIn?.max() }.max() ?? 1
        let pinned = store.pinned
        let rest = store.rows.filter { $0.slug != pinned?.slug }
        LazyVStack(spacing: 0) {
            // The place you picked comes first, then a heavier line, then everything nearby by most snow.
            if let pinned {
                row(pinned, rank: 0, maxDay: maxDay, pinned: true)
                Rectangle().fill(.white.opacity(0.28)).frame(height: 2)
            }
            ForEach(Array(rest.enumerated()), id: \.element.id) { index, row in
                self.row(row, rank: index + 1, maxDay: maxDay)
                if index < rest.count - 1 { Divider().overlay(.white.opacity(0.1)).padding(.leading, 56) }
            }
        }
        .glassCard(22)
        .padding(.horizontal)
        UpdatedLine(date: store.updatedAt).padding(.horizontal).frame(maxWidth: .infinity)
    }

    private func row(_ row: PowderRow, rank: Int, maxDay: Double, pinned: Bool = false) -> some View {
        Group {
            if sizeClass == .regular {
                Button { selected = row.slug } label: { RankRow(rank: rank, row: row, maxDay: maxDay, pinned: pinned) }
                    .background((selected ?? store.rows.first?.slug) == row.slug ? Color.white.opacity(0.08) : .clear)
            } else {
                NavigationLink(value: row.slug) { RankRow(rank: rank, row: row, maxDay: maxDay, pinned: pinned) }
            }
        }
        .buttonStyle(.plain)
        .zoomSource(row.slug, in: zoom)
    }
}

// Where Near me measures from: your location, a ski town, or any resort.
private struct NearPlacePicker: View {
    let current: NearMeStore.Home?
    let pick: (NearMeStore.Home?) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [PowderRow] = []

    private static let towns: [(String, String, Double, Double)] = [
        ("Denver", "Colorado Rockies", 39.74, -104.99), ("Vail", "Colorado", 39.64, -106.37),
        ("Salt Lake City", "Utah's Wasatch", 40.76, -111.89), ("Lake Tahoe", "California and Nevada", 39.10, -120.03),
        ("Jackson Hole", "Wyoming", 43.48, -110.76), ("Bozeman", "Montana", 45.68, -111.04),
        ("Seattle", "Washington Cascades", 47.61, -122.33), ("Vancouver", "BC Coast Mountains", 49.28, -123.12),
        ("Burlington", "Vermont", 44.48, -73.21), ("Albuquerque", "New Mexico", 35.08, -106.65)
    ]

    var body: some View {
        NavigationStack {
            List {
                if query.trimmingCharacters(in: .whitespaces).count < 2 {
                    Section {
                        Button { choose(nil) } label: {
                            row("location.fill", "My location", "Where your phone is", on: current == nil)
                        }
                    }
                    Section("Ski towns") {
                        ForEach(Self.towns, id: \.0) { name, detail, lat, lng in
                            Button { choose(.init(name: name, lat: lat, lng: lng)) } label: {
                                row("mappin.circle.fill", name, detail, on: current?.name == name)
                            }
                        }
                    }
                } else {
                    Section("Resorts") {
                        ForEach(results.filter { $0.lat != nil && $0.lng != nil }) { r in
                            Button { choose(.init(name: r.name, lat: r.lat!, lng: r.lng!)) } label: {
                                row("mountain.2.fill", r.name, r.region, on: current?.name == r.name)
                            }
                        }
                        if results.isEmpty { Text("No resorts match \"\(query)\"").foregroundStyle(Brand.label) }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Brand.ink)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search resorts")
            .task(id: query) {
                let q = query.trimmingCharacters(in: .whitespaces)
                guard q.count >= 2 else { results = []; return }
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled else { return }
                results = (try? await NativeAPI.search(q)) ?? []
            }
            .navigationTitle("Show mountains near")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .tint(.white)
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
    }

    private func choose(_ home: NearMeStore.Home?) {
        Analytics.capture("near_place_picked", ["place": home?.name ?? "my_location"])
        pick(home)
        dismiss()
    }

    private func row(_ symbol: String, _ title: String, _ detail: String, on: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).foregroundStyle(Brand.snow).frame(width: 26)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).foregroundStyle(.white)
                Text(detail).font(.footnote).foregroundStyle(Brand.label)
            }
            Spacer()
            if on { Image(systemName: "checkmark").foregroundStyle(Brand.snow).fontWeight(.semibold) }
        }
        .contentShape(Rectangle())
    }
}
