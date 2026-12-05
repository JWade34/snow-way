import CoreLocation
import SwiftUI

@MainActor @Observable
final class NearMeStore: NSObject, CLLocationManagerDelegate {
    enum Phase: Equatable { case asking, locating, loading, loaded, denied, failed }

    var phase: Phase = .asking
    var rows: [PowderRow] = []
    var updatedAt: Date?
    private let manager = CLLocationManager()
    private var spot: CLLocationCoordinate2D?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer // a city is plenty; the spot never leaves the phone except as a search
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: phase = .locating
        case .denied, .restricted: phase = .denied
        default: phase = .asking
        }
    }

    func ask() {
        manager.requestWhenInUseAuthorization()
    }

    func refresh() async {
        if let spot { await load(spot) } else if phase == .locating || phase == .loaded || phase == .failed { manager.requestLocation() }
    }

    func start() {
        if phase == .locating { manager.requestLocation() }
    }

    private func load(_ c: CLLocationCoordinate2D) async {
        if rows.isEmpty { phase = .loading }
        do {
            let feed = try await NativeAPI.powder(pass: PassChoice.saved.apiValue, near: (c.latitude, c.longitude), limit: 30)
            rows = feed.resorts
            SeenRows.remember(rows)
            updatedAt = NativeAPI.parseStamp(feed.updatedAt)
            phase = .loaded
        } catch {
            if rows.isEmpty { phase = .failed }
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            switch status {
            case .authorizedWhenInUse, .authorizedAlways:
                if self.phase == .asking || self.phase == .denied { self.phase = .locating }
                manager.requestLocation()
            case .denied, .restricted: self.phase = .denied
            default: break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let c = locations.last?.coordinate else { return }
        Task { @MainActor in
            self.spot = c
            await self.load(c)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in if self.rows.isEmpty { self.phase = .failed } }
    }
}

// Resorts within 300 miles, ranked by snow, with the drive distance shown on each row.
struct NearMeView: View {
    @State private var store = NearMeStore()
    @State private var router = NativeRouter.shared
    @Namespace private var zoom

    var body: some View {
        NavigationStack(path: $router.nearPath) {
            ScrollView {
                VStack(spacing: 16) {
                    switch store.phase {
                    case .asking:
                        ContentUnavailableView {
                            Label("Powder near you", systemImage: "location.fill")
                        } description: {
                            Text("See the resorts within 300 miles, ranked by how much snow is coming. Your location stays on your phone.")
                        } actions: {
                            Button("Use my location") { store.ask() }.buttonStyle(PrimaryButtonStyle(compact: true))
                        }
                        .padding(.top, 60)
                    case .denied:
                        ContentUnavailableView {
                            Label("Location is off", systemImage: "location.slash")
                        } description: {
                            Text("Turn on location for SnowWay in Settings to see resorts near you.")
                        } actions: {
                            Button("Open Settings") {
                                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                            }
                            .buttonStyle(PrimaryButtonStyle(compact: true))
                        }
                        .padding(.top, 60)
                    case .locating, .loading:
                        VStack(spacing: 12) {
                            Text("Finding resorts near you").font(.subheadline).foregroundStyle(Brand.muted)
                            LoadingRows(count: 7)
                        }
                        .padding(.horizontal).padding(.top, 8)
                    case .failed:
                        ContentUnavailableView {
                            Label("No connection", systemImage: "wifi.slash")
                        } description: {
                            Text("Nearby resorts couldn't load.")
                        } actions: {
                            Button("Try again") { Task { await store.refresh() } }.buttonStyle(PrimaryButtonStyle(compact: true))
                        }
                        .padding(.top, 60)
                    case .loaded:
                        list
                    }
                }
                .padding(.bottom, 24)
                .readableColumn()
            }
            .background(Brand.ink)
            .navigationTitle("Near me")
            .navigationDestination(for: String.self) { slug in ResortDetailView(slug: slug).zoomDestination(slug, in: zoom) }
            .refreshable { await store.refresh() }
            .onAppear { store.start() }
        }
        .tint(.white)
    }

    @ViewBuilder private var list: some View {
        if store.rows.isEmpty {
            ContentUnavailableView("No resorts within 300 miles", systemImage: "mountain.2",
                                   description: Text("Search for a resort on the Powder tab."))
                .padding(.top, 40)
        } else {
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
            .padding(.top, 8)
            UpdatedLine(date: store.updatedAt).padding(.horizontal)
        }
    }
}
