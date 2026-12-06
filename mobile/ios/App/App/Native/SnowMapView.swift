import MapKit
import SwiftUI

// The week's snow on real 3D terrain: every resort with snow coming is a glowing marker sized by its total.
// Opens tilted over the #1 resort; tap a marker for its card, tap the card for the forecast.
struct SnowMapView: View {
    static let route = "snow-map"
    // A resort opened from somewhere with no card to zoom out of (the map, search): a plain push.
    static func plain(_ slug: String) -> String { "open:" + slug }

    let store: PowderStore // the Powder list's store, so a pass picked here changes the list too
    private var pass: PassChoice { store.pass }
    @State private var loadedPass: PassChoice?
    @State private var rows: [PowderRow] = []
    @State private var phase: PowderStore.Phase = .loading
    @State private var camera: MapCameraPosition = .automatic
    @State private var selected: String?
    @State private var satellite = false
    @State private var router = NativeRouter.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var snowy: [PowderRow] { rows.filter { $0.week > 0 && $0.lat != nil && $0.lng != nil } }
    private var picked: PowderRow? { selected.flatMap { s in rows.first { $0.slug == s } } }

    var body: some View {
        Map(position: $camera, selection: $selected) {
            ForEach(snowy) { row in
                Annotation(row.name, coordinate: CLLocationCoordinate2D(latitude: row.lat!, longitude: row.lng!), anchor: .center) {
                    SnowMarker(inches: row.week, selected: row.slug == selected)
                        .accessibilityLabel("\(row.name), \(row.week) inches in the next 7 days")
                }
                .annotationTitles(row.slug == selected ? .visible : .hidden)
                .tag(row.slug)
            }
        }
        .mapStyle(satellite ? .imagery(elevation: .realistic) : .standard(elevation: .realistic, emphasis: .muted, pointsOfInterest: .excludingAll))
        .preferredColorScheme(.dark)
        .mapControls {
            MapCompass()
            MapPitchToggle()
            MapScaleView()
        }
        .safeAreaInset(edge: .top) {
            HStack {
                PassMenu(selected: pass) { choice in Task { await store.choose(choice) } }
                    .background(.ultraThinMaterial, in: Capsule()) // readable over the map
                Spacer()
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        .safeAreaInset(edge: .bottom) {
            if let row = picked {
                card(row).padding(.horizontal).padding(.bottom, 8).readableColumn(560)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if phase == .loaded && snowy.isEmpty {
                Text(pass == .all ? "No snow in the 7-day forecast yet." : "No \(pass.label) resort has snow in the forecast yet.")
                    .font(.subheadline.weight(.semibold)).padding(14).frame(maxWidth: .infinity)
                    .glassCard(18).padding()
            } else if phase == .failed {
                Button("The map couldn't load. Try again") { loadedPass = nil; Task { await load() } }
                    .font(.subheadline.weight(.semibold)).padding(14).frame(maxWidth: .infinity)
                    .glassCard(18).padding()
            }
        }
        .overlay {
            if phase == .loading { ProgressView().controlSize(.large).tint(.white) }
        }
        .animation(.snappy, value: selected)
        .sensoryFeedback(.selection, trigger: selected)
        .navigationTitle("Snow map")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { satellite.toggle() } label: { Image(systemName: satellite ? "map" : "globe.americas.fill") }
                    .accessibilityLabel(satellite ? "Show the terrain map" : "Show satellite")
            }
        }
        // Loads on first open and when the pass changes. Coming back from a resort keeps the camera and the pick.
        .onAppear { Analytics.screen("snow_map") }
        .task(id: pass) { if loadedPass != pass { await load() } }
    }

    private func card(_ row: PowderRow) -> some View {
        Button { router.powderPath.append(Self.plain(row.slug)) } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.name).font(.headline).foregroundStyle(.white).lineLimit(1)
                    Text(row.region).font(.subheadline).foregroundStyle(Brand.label).lineLimit(1)
                    if let days = row.dailyIn { SnowBars(values: days, height: 22, barWidth: 5).padding(.top, 4) }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text(row.week.inches).font(.snowNumber(34)).foregroundStyle(Brand.snow)
                    Text("next 7 days").font(.caption2.weight(.semibold)).foregroundStyle(Brand.label)
                }
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Brand.label)
            }
            .padding(16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .glassCard(22)
        .accessibilityHint("Shows the full forecast")
    }

    private func load() async {
        if rows.isEmpty, let saved = SavedCopy.read(PowderFeed.self, "map-\(pass.rawValue)") { rows = saved.resorts; phase = .loaded }
        if rows.isEmpty { phase = .loading }
        let asked = pass
        do {
            let fresh = try await NativeAPI.powder(pass: asked.apiValue, limit: 150, map: true, saveAs: "map-\(asked.rawValue)").resorts
            guard !Task.isCancelled, asked == pass else { return } // a newer pass was picked meanwhile
            rows = fresh
            loadedPass = asked
            SeenRows.remember(rows)
            phase = .loaded
            selected = nil
            guard let top = snowy.first, let lat = top.lat, let lng = top.lng else { return }
            #if DEBUG
            if let slug = ProcessInfo.processInfo.environment["SNOWWAY_MAP_PICK"] { selected = slug }
            #endif
            // Tilted over the week's #1, like flying in.
            let to = MapCameraPosition.camera(MapCamera(centerCoordinate: CLLocationCoordinate2D(latitude: lat, longitude: lng),
                                                        distance: 900_000, heading: 15, pitch: 50))
            if reduceMotion { camera = to } else { withAnimation(.easeInOut(duration: 1.6)) { camera = to } }
        } catch {
            if rows.isEmpty { phase = .failed }
        }
    }
}

// A glowing snow total, bigger for bigger storms.
struct SnowMarker: View {
    let inches: Int
    var selected = false

    var body: some View {
        let size = 26 + min(CGFloat(inches), 50) * 0.55
        ZStack {
            Circle().fill(Brand.snow.opacity(0.35)).frame(width: size * 1.5, height: size * 1.5).blur(radius: 8)
            Circle()
                .fill(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                .frame(width: size, height: size)
                .overlay(Circle().strokeBorder(.white.opacity(0.8), lineWidth: selected ? 3 : 1.5))
                .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
            Text("\(inches)″")
                .font(.snowNumber(max(11, size * 0.34), weight: .heavy))
                .foregroundStyle(Brand.ink)
                .minimumScaleFactor(0.6)
                .frame(width: size - 6)
        }
        .scaleEffect(selected ? 1.25 : 1)
        .animation(.snappy, value: selected)
    }
}
