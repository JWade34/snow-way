import SwiftUI
import UserNotifications

// The Alerts tab, native: what this phone gets (big storms, resorts, crews, the Thursday report, gear sales), the
// alerts it got lately, and your pass. Every change goes to the same endpoints the website uses and is mirrored into
// the website's own storage, so its buttons always agree.
@MainActor @Observable
final class AlertsStore {
    enum Phase: Equatable { case loading, loaded, failed }
    var phase: Phase = .loading
    var permission: UNAuthorizationStatus = .notDetermined
    var settings = NativeAlerts.Settings.none
    var inbox: [NativeAlerts.InboxItem] = []
    var fresh: Set<Int> = [] // unseen when you opened the tab: they keep their dot for this visit
    var busy: Set<String> = []
    private var writes = 0 // a load that started before the last change doesn't flip a switch back
    var failedAction = false

    var anywhere: NativeAlerts.Followed? { settings.alerts.first { $0.isAnywhere } }
    var resorts: [NativeAlerts.Followed] { settings.alerts.filter { $0.resortId != nil } }
    func crewAlert(_ token: String) -> NativeAlerts.Followed? { settings.alerts.first { $0.crewToken == token } }

    // What this phone had last time, on screen before the first frame (settings change only when you change them).
    private struct Snapshot: Codable { let settings: NativeAlerts.Settings; let inbox: [NativeAlerts.InboxItem] }

    init() {
        if let saved = SavedCopy.read(Snapshot.self, "alerts") {
            settings = saved.settings
            inbox = saved.inbox
            phase = .loaded
        }
    }

    func load() async {
        permission = await NativeAlerts.permission()
        #if DEBUG
        if let demo = ProcessInfo.processInfo.environment["SNOWWAY_DEMO_ALERTS"] { self.demo(demo); return } // screenshots
        #endif
        let started = writes
        guard let s = await NativeAlerts.settings() else {
            if settings.alerts.isEmpty { phase = .failed }
            return
        }
        if started == writes { settings = s }
        if let items = await NativeAlerts.inbox() { inbox = items } // a failed ask keeps the list
        fresh.formUnion(inbox.filter { !$0.seen }.map(\.id))
        phase = .loaded
        if let data = try? JSONEncoder().encode(Snapshot(settings: settings, inbox: inbox)) { SavedCopy.write(data, as: "alerts") }
        // Seen only when someone is actually looking at the Alerts tab (it reloads in the background too).
        guard AppShell.current?.selectedIndex == 4 else { return }
        if !fresh.isEmpty { await NativeAlerts.markSeen() }
        AppShell.current?.setAlertsBadge(0)
    }

    // Turns an alert on or off, then reloads what the server says.
    func toggle(id: String, on: Bool, resortId: Int? = nil, crewToken: String? = nil) async {
        guard !busy.contains(id) else { return }
        writes += 1
        busy.insert(id)
        defer { busy.remove(id) }
        let ok: Bool
        if on {
            ok = await NativeAlerts.enable(resortId: resortId, crewToken: crewToken)
            if !ok { permission = await NativeAlerts.permission() }
        } else {
            ok = await NativeAlerts.turnOff(.init(resortId: resortId, crewToken: crewToken, thresholdInches: nil, label: ""))
        }
        failedAction = !ok && permission != .denied
        if let s = await NativeAlerts.settings() { settings = s }
    }

    func set(_ setting: String, on: Bool) async {
        guard !busy.contains(setting) else { return }
        writes += 1
        busy.insert(setting)
        defer { busy.remove(setting) }
        failedAction = !(await NativeAlerts.set(setting, on: on))
        if let s = await NativeAlerts.settings() { settings = s }
    }

    #if DEBUG
    // SNOWWAY_DEMO_ALERTS=full shows a phone with alerts on; =empty a phone with none; =denied notifications off.
    private func demo(_ kind: String) {
        if kind == "denied" { permission = .denied }
        if kind == "full" || kind == "denied" {
            settings = .init(deals: false, weekly: true, alerts: [
                .init(resortId: nil, crewToken: nil, thresholdInches: 6, label: "Biggest storms anywhere"),
                .init(resortId: 1, crewToken: nil, thresholdInches: 6, label: "Alta"),
                .init(resortId: 2, crewToken: nil, thresholdInches: 12, label: "Mt. Baker"),
            ])
            func stamp(_ hours: Double) -> String { ISO8601DateFormatter().string(from: Date.now.addingTimeInterval(-hours * 3600)) }
            inbox = [
                .init(id: 1, title: "Alta: 22″ in the next 3 days", body: "Snow starts Monday around 2 AM. Tap for the forecast and places to stay.", url: "/resorts/alta", at: stamp(2), seen: false),
                .init(id: 2, title: "Thursday Powder Report", body: "Mt. Baker, Whistler Blackcomb and Timberline lead the week.", url: "/", at: stamp(50), seen: true),
            ]
            fresh = [1]
        }
        phase = .loaded
    }
    #endif
}

struct AlertsView: View {
    @AppStorage("snowway.emailSaved") private var emailSaved = false
    @State private var store = AlertsStore()
    @State private var crews = CrewsStore()
    @State private var path: [String] = []
    @State private var adding = false
    @State private var pass: PassChoice = .saved
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    switch store.phase {
                    case .loading:
                        LoadingBlock(height: 120, radius: 22)
                        LoadingRows(count: 4)
                    case .failed:
                        WaitingForConnection(what: "your alerts", rows: 4) { await store.load() }.padding(.horizontal, -16)
                    case .loaded:
                        loaded
                    }
                }
                .padding()
                .padding(.bottom, 24)
                .readableColumn()
            }
            .background { SkyBackground(mood: .cloudy, height: 360).ignoresSafeArea() }
            .onReceive(NotificationCenter.default.publisher(for: .snowWayTabReselected)) { note in
                if note.object as? Int == 4 { path = [] } // tapping this tab again: back to its main screen
            }
            .navigationTitle("Alerts")
            .navigationDestination(for: String.self) { slug in ResortDetailView(slug: slug) }
            .toolbarBackground(.hidden, for: .navigationBar)
            .refreshable { await store.load() }
            .task { await store.load() }
            .onAppear { Analytics.screen("alerts") }
            .task { await crews.load() }
            #if DEBUG
            .task { if ProcessInfo.processInfo.environment["SNOWWAY_SHEET"] == "add" { adding = true } } // screenshots
            #endif
            .onChange(of: scenePhase) { _, phase in if phase == .active { Task { await store.load() } } }
            .sheet(isPresented: $adding) { AddResortAlert(store: store) }
            .sensoryFeedback(.selection, trigger: pass)
            .onReceive(NotificationCenter.default.publisher(for: .snowWayPassChanged)) { _ in pass = .saved }
        }
        .tint(.white)
    }

    @ViewBuilder private var loaded: some View {
        permissionCard
        if !store.inbox.isEmpty { recent }
        whatYouGet
        if !emailSaved {
            EmailSignup(placement: "alerts_tab", title: "The Powder Report by email", detail: "The same Thursday report in your inbox, with where to stay. Unsubscribe anytime.").padding(16).glassCard(22)
        }
        resortsCard
        if !crews.crews.isEmpty { crewsCard }
        passCard
        AppIconChoice()
        Button { AppShell.openWeb("/notifications") } label: {
            Label("Home airport and more settings", systemImage: "airplane")
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity).padding(.vertical, 6)
        }
        .glassButton()
        .accessibilityHint("Opens the full settings page")
    }

    // Before iOS has asked, a soft ask with an example. After a no, the way to Settings.
    @ViewBuilder private var permissionCard: some View {
        if store.permission == .denied {
            VStack(alignment: .leading, spacing: 10) {
                Label("Notifications are off for SnowWay", systemImage: "bell.slash.fill")
                    .font(.headline).foregroundStyle(Brand.amber)
                Text("Turn them on in Settings to hear about big storms.")
                    .font(.subheadline).foregroundStyle(Brand.label)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(18)
            .glassCard(22)
        } else if store.settings.alerts.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text("Hear about big storms first").font(.title2.weight(.heavy)).foregroundStyle(.white)
                Text("One notification when a big storm lines up. No spam.").font(.subheadline).foregroundStyle(Brand.label)
                ExampleAlert()
                Button {
                    Task { await store.toggle(id: "resort:all", on: true) }
                } label: {
                    HStack(spacing: 8) {
                        if store.busy.contains("resort:all") { ProgressView().tint(Brand.ink) }
                        Text("Turn on powder alerts")
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(store.busy.contains("resort:all"))
                if store.failedAction {
                    Text("That didn't go through. Check your signal and try again.").font(.footnote).foregroundStyle(Brand.amber)
                }
            }
            .padding(18)
            .glassCard(24)
        }
    }

    private var recent: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel("Recent alerts")
            ForEach(Array(store.inbox.prefix(8).enumerated()), id: \.element.id) { index, item in
                Button {
                    if let url = item.url { AppShell.route(url) }
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Circle()
                            .fill(store.fresh.contains(item.id) ? Brand.snow : .clear)
                            .frame(width: 8, height: 8).padding(.top, 7)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.title).font(.body.weight(.semibold)).foregroundStyle(.white).multilineTextAlignment(.leading)
                            if let body = item.body {
                                Text(body).font(.subheadline).foregroundStyle(Brand.label).multilineTextAlignment(.leading)
                            }
                            if let date = item.date {
                                Text(date, format: .relative(presentation: .named)).font(.caption).foregroundStyle(Brand.muted)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(store.fresh.contains(item.id) ? "New. " : "")\(item.title). \(item.body ?? "")")
                if index < min(store.inbox.count, 8) - 1 { Divider().overlay(.white.opacity(0.1)) }
            }
        }
        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 4)
        .glassCard(22)
    }

    private var whatYouGet: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel("What you get")
            SettingRow(title: "Biggest storms anywhere", detail: "When a big storm lines up at any resort",
                       isOn: store.anywhere != nil, busy: store.busy.contains("resort:all")) { on in
                Task { await store.toggle(id: "resort:all", on: on) }
            }
            Divider().overlay(.white.opacity(0.1))
            SettingRow(title: "Thursday Powder Report", detail: "The week's 3 snowiest resorts, once a week",
                       isOn: store.settings.weekly, busy: store.busy.contains("weekly"), disabled: store.settings.alerts.isEmpty) { on in
                Task { await store.set("weekly", on: on) }
            }
            Divider().overlay(.white.opacity(0.1))
            SettingRow(title: "Big gear sales", detail: "A few a season, delivered quietly",
                       isOn: store.settings.deals, busy: store.busy.contains("deals"), disabled: store.settings.alerts.isEmpty) { on in
                Task { await store.set("deals", on: on) }
            }
            if store.settings.alerts.isEmpty {
                Text("Turn on powder alerts above to choose these.").font(.footnote).foregroundStyle(Brand.muted).padding(.bottom, 12)
            }
        }
        .padding(.horizontal, 16).padding(.top, 14)
        .glassCard(22)
    }

    private var resortsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel("Resorts")
            if store.resorts.isEmpty {
                Text("Follow a resort and hear when a storm lines up there.").font(.subheadline).foregroundStyle(Brand.label)
                    .padding(.bottom, 12)
            }
            ForEach(store.resorts) { alert in
                let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
                layout {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(alert.label).font(.body.weight(.semibold)).foregroundStyle(.white)
                        Text("When \(alert.thresholdInches ?? 6)″ or more is coming").font(.footnote).foregroundStyle(Brand.label)
                    }
                    if !typeSize.isAccessibilitySize { Spacer(minLength: 8) }
                    Button {
                        Task { await store.toggle(id: alert.id, on: false, resortId: alert.resortId) }
                    } label: {
                        if store.busy.contains(alert.id) { ProgressView() } else { Text("Turn off").font(.subheadline.weight(.semibold)) }
                    }
                    .glassButton()
                    .disabled(store.busy.contains(alert.id))
                    .accessibilityLabel("Turn off \(alert.label) alerts")
                }
                .padding(.vertical, 12)
                Divider().overlay(.white.opacity(0.1))
            }
            Button { adding = true } label: {
                Label("Add a resort", systemImage: "plus.circle.fill").font(.body.weight(.semibold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 14)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16).padding(.top, 14)
        .glassCard(22)
    }

    private var crewsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel("Crews")
            ForEach(Array(crews.crews.enumerated()), id: \.element.id) { index, crew in
                let id = "crew:\(crew.token)"
                SettingRow(title: "\(crew.name) crew", detail: "When a resort the crew can ski gets a big storm",
                           isOn: store.crewAlert(crew.token) != nil, busy: store.busy.contains(id)) { on in
                    Task { await store.toggle(id: id, on: on, crewToken: crew.token) }
                }
                if index < crews.crews.count - 1 { Divider().overlay(.white.opacity(0.1)) }
            }
        }
        .padding(.horizontal, 16).padding(.top, 14)
        .glassCard(22)
    }

    private var passCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Your ski pass").padding(.horizontal)
            Text("Powder, Siri and the widgets put the resorts you can ski first.").font(.subheadline).foregroundStyle(Brand.label)
                .padding(.horizontal)
            PassChips(selected: pass) { choice in
                pass = choice
                NativeAlerts.savePass(choice)
            }
        }
        .padding(.vertical, 14)
        .glassCard(22)
    }
}

struct SectionLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.caption.weight(.bold)).textCase(.uppercase).foregroundStyle(Brand.label)
            .padding(.bottom, 4)
            .accessibilityAddTraits(.isHeader)
    }
}

// One switch with a line of detail under it.
private struct SettingRow: View {
    let title: String
    let detail: String
    let isOn: Bool
    var busy = false
    var disabled = false
    let change: (Bool) -> Void

    var body: some View {
        Toggle(isOn: Binding(get: { isOn }, set: { change($0) })) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold)).foregroundStyle(.white)
                Text(detail).font(.footnote).foregroundStyle(Brand.label)
            }
        }
        .tint(.green) // the system's own on color: the screen's white tint would hide the switch
        .disabled(busy || disabled)
        .opacity(disabled ? 0.5 : 1)
        .padding(.vertical, 12)
        .sensoryFeedback(.selection, trigger: isOn)
    }
}

// What an alert looks like, so the ask isn't a mystery.
private struct ExampleAlert: View {
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "snowflake").font(.title3).foregroundStyle(Brand.ink)
                .frame(width: 40, height: 40).background(Brand.snow, in: RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                Text("SnowWay").font(.caption.weight(.semibold)).foregroundStyle(Brand.muted)
                Text("Big storm lining up").font(.headline).foregroundStyle(.white)
                Text("Tap for the forecast and places to stay.").font(.subheadline).foregroundStyle(Brand.label)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Example notification: Big storm lining up. Tap for the forecast and places to stay.")
    }
}

// Search a resort and follow it.
private struct AddResortAlert: View {
    let store: AlertsStore
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [PowderRow] = []
    @State private var working: String?
    @State private var missed = false

    var body: some View {
        NavigationStack {
            List {
                if missed {
                    Text("That didn't go through. Check notifications are on and try again.").foregroundStyle(Brand.amber)
                        .listRowBackground(Color.clear)
                }
                ForEach(results) { row in
                    let following = store.resorts.contains { $0.label == row.name }
                    Button {
                        Task { await follow(row) }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(row.name).font(.body.weight(.semibold)).foregroundStyle(.white)
                                Text(row.region).font(.footnote).foregroundStyle(Brand.muted)
                            }
                            Spacer()
                            if working == row.slug { ProgressView() }
                            else { Image(systemName: following ? "bell.fill" : "bell.badge").foregroundStyle(following ? Brand.snow : .white) }
                        }
                    }
                    .disabled(following || working != nil)
                    .listRowBackground(Color.white.opacity(0.06))
                    .accessibilityLabel(following ? "\(row.name), alerts on" : "Get \(row.name) alerts")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Brand.ink)
            .overlay {
                if query.count < 2 {
                    ContentUnavailableView("Find a resort", systemImage: "magnifyingglass",
                                           description: Text("Type a resort's name to follow it."))
                } else if results.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .navigationTitle("Add a resort")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Resort name")
            .task(id: query) {
                let q = query.trimmingCharacters(in: .whitespaces)
                guard q.count >= 2 else { results = []; return }
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled else { return }
                results = (try? await NativeAPI.search(q)) ?? []
            }
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }
        .tint(.white)
        .preferredColorScheme(.dark)
    }

    private func follow(_ row: PowderRow) async {
        working = row.slug
        defer { working = nil }
        guard let id = (try? await NativeAPI.forecast(row.slug))?.id else { missed = true; return }
        await store.toggle(id: "resort:\(id)", on: true, resortId: id)
        if store.resorts.contains(where: { $0.resortId == id }) { dismiss() } else { missed = true }
    }
}

// The app icon: cyan (the default) or midnight. Both are the same contour peak.
struct AppIconChoice: View {
    @State private var current = UIApplication.shared.alternateIconName

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel("App icon")
            HStack(spacing: 16) {
                tile(nil, image: "IconCyan", label: "Cyan")
                tile("AppIconMidnight", image: "IconMidnight", label: "Midnight")
                Spacer()
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(22)
    }

    private func tile(_ name: String?, image: String, label: String) -> some View {
        let on = current == name
        return Button {
            guard !on else { return }
            UIApplication.shared.setAlternateIconName(name) { error in
                if error == nil {
                    current = name
                    Analytics.capture("app_icon_changed", ["icon": label.lowercased()])
                }
            }
        } label: {
            VStack(spacing: 6) {
                Image(image).resizable().frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).strokeBorder(on ? .white : .white.opacity(0.15), lineWidth: on ? 3 : 1))
                Text(label).font(.caption.weight(.semibold)).foregroundStyle(on ? .white : Brand.label)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(label) app icon")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
