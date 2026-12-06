import CoreLocation
import SwiftUI

// Near me, never empty. Before you share your location it guesses roughly where you are from the phone's time zone
// and shows the closest mountains to that city. With your location: resorts within 300 miles ranked by snow, or,
// if you live far from the mountains (most people do), the closest mountains at any distance.
@MainActor @Observable
final class NearMeStore: NSObject, CLLocationManagerDelegate {
    enum Phase: Equatable { case loading, loaded, failed }
    enum Source: Equatable { case guess(String), located, denied }

    var phase: Phase = .loading
    var source: Source = .guess("")
    var farAway = false // nothing within 300 miles: the list is the closest mountains, nearest first
    var rows: [PowderRow] = []
    var updatedAt: Date?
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
            source = saved.located ? .located : .guess(saved.place)
            phase = .loaded
        }
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer // a city is plenty; the spot never leaves the phone except as a search
    }

    var canAsk: Bool { manager.authorizationStatus == .notDetermined }
    var locationOff: Bool { [.denied, .restricted].contains(manager.authorizationStatus) }

    func start() {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            if spot == nil { manager.requestLocation() }
            if rows.isEmpty { Task { await loadGuess() } } // something to look at while the phone finds you
        default:
            Task { await loadGuess() } // refreshes the saved list quietly
        }
    }

    func ask() { manager.requestWhenInUseAuthorization() }

    func refresh() async {
        if let spot { await load(spot, source: .located) } else { await loadGuess() }
    }

    private func loadGuess() async {
        let guess = TimeZoneCity.guess()
        guard spot == nil else { return }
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
            rows = feed.resorts
            farAway = far
            self.source = source
            let place: String = if case .guess(let city) = source { city } else { "your area" }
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
            if status == .authorizedWhenInUse || status == .authorizedAlways { manager.requestLocation() }
            else if status == .denied || status == .restricted, self.spot == nil { await self.loadGuess() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let c = locations.last?.coordinate else { return }
        Task { @MainActor in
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
    @Namespace private var zoom

    var body: some View {
        NavigationStack(path: $router.nearPath) {
            ScrollViewReader { proxy in
            ScrollView {
                Color.clear.frame(height: 0).id("top")
                VStack(alignment: .leading, spacing: 14) {
                    switch store.phase {
                    case .loading:
                        LoadingRows(count: 7).padding(.horizontal).padding(.top, 8)
                    case .failed:
                        WaitingForConnection(what: "nearby resorts", rows: 6) { await store.refresh() }.padding(.top, 8)
                    case .loaded:
                        locationCard
                        heading
                        list
                    }
                }
                .padding(.bottom, 24)
                .readableColumn()
            }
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
            .navigationTitle("Near me")
            .navigationDestination(for: String.self) { slug in ResortDetailView(slug: slug).zoomDestination(slug, in: zoom) }
            .refreshable { await store.refresh() }
            .onAppear { store.start(); Analytics.screen("near_me") }
            .onReceive(NotificationCenter.default.publisher(for: .snowWayPassChanged)) { _ in Task { await store.refresh() } }
            .animation(.snappy, value: store.source)
        }
        .tint(.white)
    }

    // Before we know where you are: a short, friendly ask. Location off: how to turn it on. Located: nothing.
    @ViewBuilder private var locationCard: some View {
        if store.source != .located {
            HStack(spacing: 14) {
                Image(systemName: store.locationOff ? "location.slash.fill" : "location.fill")
                    .font(.title3).foregroundStyle(.white)
                    .frame(width: 44, height: 44).background(.white.opacity(0.1), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.locationOff ? "Location is off" : "Exact drive distances")
                        .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                    Text(store.locationOff ? "Turn it on in Settings for exact drive distances." : "Your location stays on your phone.")
                        .font(.footnote).foregroundStyle(Brand.label)
                }
                Spacer(minLength: 8)
                Button(store.locationOff ? "Settings" : "Allow") {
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
        case .guess(let city): city
        case .denied: "your area"
        }
        let title = store.farAway ? "The closest mountains to \(place)" : (store.source == .located ? "Within 300 miles, most snow first" : "Near \(place), most snow first")
        return VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.title3.weight(.bold)).foregroundStyle(.white)
            if store.farAway {
                Text("Nearest first, with this week's snow.").font(.footnote).foregroundStyle(Brand.label)
            }
        }
        .padding(.horizontal)
        .padding(.top, 6)
    }

    @ViewBuilder private var list: some View {
        let maxDay = store.rows.compactMap { $0.dailyIn?.max() }.max() ?? 1
        LazyVStack(spacing: 0) {
            ForEach(Array(store.rows.enumerated()), id: \.element.id) { index, row in
                NavigationLink(value: row.slug) { RankRow(rank: index + 1, row: row, maxDay: maxDay) }
                    .buttonStyle(.plain)
                    .zoomSource(row.slug, in: zoom)
                if index < store.rows.count - 1 { Divider().overlay(.white.opacity(0.1)).padding(.leading, 56) }
            }
        }
        .glassCard(22)
        .padding(.horizontal)
        UpdatedLine(date: store.updatedAt).padding(.horizontal).frame(maxWidth: .infinity)
    }
}
