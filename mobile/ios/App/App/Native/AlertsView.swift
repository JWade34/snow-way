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
        guard AlertsBadge.shared.open else { return }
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

    // Plus: this resort's inches and the 5 AM overnight total.
    func update(_ alert: NativeAlerts.Followed, threshold: Int? = nil, overnight: Bool? = nil) async {
        guard let resortId = alert.resortId, !busy.contains(alert.id) else { return }
        writes += 1
        busy.insert(alert.id)
        defer { busy.remove(alert.id) }
        failedAction = !(await NativeAlerts.enable(resortId: resortId, threshold: threshold, overnight: overnight))
        if let s = await NativeAlerts.settings() { settings = s }
        Analytics.capture("plus_feature_used", ["feature": overnight != nil ? "overnight" : "inches",
                                                 "threshold": threshold ?? 0, "overnight": overnight ?? false])
    }

    // Tapping an alert: its dot goes, then its page opens (the sheet closes first; AppShell.route does that).
    func open(_ item: NativeAlerts.InboxItem) {
        fresh.remove(item.id)
        Analytics.capture("alert_opened", ["url": item.url ?? ""])
        Task { await NativeAlerts.markSeen(ids: [item.id]) }
        if let url = item.url { AppShell.route(url) }
    }

    // Delete one alert from the list, or every one ("Clear all"). Gone on the website's list too.
    func remove(_ items: [NativeAlerts.InboxItem], all: Bool = false) {
        let ids = Set(items.map(\.id))
        inbox.removeAll { ids.contains($0.id) }
        fresh.subtract(ids)
        if let data = try? JSONEncoder().encode(Snapshot(settings: settings, inbox: inbox)) { SavedCopy.write(data, as: "alerts") }
        Task { await NativeAlerts.clear(ids: all ? nil : Array(ids)) }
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
                .init(resortId: 1, crewToken: nil, thresholdInches: 6, overnight: true, label: "Alta"),
                .init(resortId: 2, crewToken: nil, thresholdInches: 12, label: "Mt. Baker"),
            ])
            func stamp(_ hours: Double) -> String { ISO8601DateFormatter().string(from: Date.now.addingTimeInterval(-hours * 3600)) }
            inbox = [
                .init(id: 1, title: "Alta: 22″ in the next 3 days", body: "Snow starts Monday around 2 AM. Tap for the forecast and places to stay.", url: "/resorts/alta", at: stamp(2), seen: false),
                .init(id: 2, title: "Thursday Powder Report", body: "Mt. Baker, Whistler Blackcomb and Timberline lead the week.", url: "/", at: stamp(50), seen: true),
            ]
            fresh = [1]
        }
        if kind == "resorts" { // the resort alerts at the top, for screenshots of the Plus controls
            settings = .init(deals: false, weekly: true, alerts: [
                .init(resortId: 1, crewToken: nil, thresholdInches: 6, overnight: true, label: "Alta"),
                .init(resortId: 2, crewToken: nil, thresholdInches: 12, label: "Mt. Baker"),
            ])
            permission = .authorized
        }
        phase = .loaded
    }
    #endif
}

// Unseen alerts (a dot on your profile picture) and whether the Alerts sheet is open (only then are they "seen").
@MainActor @Observable
final class AlertsBadge {
    static let shared = AlertsBadge()
    var unseen = 0
    var open = false
}

struct AlertsView: View {
    var onDone: (() -> Void)? = nil // set when shown as a sheet (2.1: Alerts lives in your profile)
    @AppStorage("snowway.emailSaved") private var emailSaved = false
    @State private var store = AlertsStore()
    @State private var crews = CrewsStore()
    @State private var path: [String] = []
    @State private var scrolled = false
    @State private var adding = false
    @State private var clearing = false
    @State private var plusFrom: String?
    private var plusShown: Binding<Bool> { Binding(get: { plusFrom != nil }, set: { if !$0 { plusFrom = nil } }) }
    @State private var plus = PlusStore.shared
    @State private var pass: PassChoice = .saved
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                TabTitle(title: "Alerts", scrolled: $scrolled, profile: false) { EmptyView() }.readableColumn()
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
                _ = note // Alerts is a sheet now (no tab to tap again)
            }
            .tabTitleBar("Alerts", scrolled: scrolled)
            .toolbar { if let onDone { ToolbarItem(placement: .confirmationAction) { Button("Done", action: onDone) } } }
            .onDisappear { AlertsBadge.shared.open = false }
            .sheet(isPresented: plusShown) { PlusSheet(from: plusFrom ?? "alerts") }
            .navigationDestination(for: String.self) { slug in ResortDetailView(slug: slug) }
            .toolbarBackground(.hidden, for: .navigationBar)
            .refreshable { await store.load() }
            .task { await store.load() }
            .onAppear { Analytics.screen("alerts") }
            .task { await crews.load() }
            #if DEBUG
            .task { if ProcessInfo.processInfo.environment["SNOWWAY_SHEET"] == "add" { adding = true } } // screenshots
            .task { // SNOWWAY_TAP_ALERT=1 taps the first recent alert after 3 s: the sheet should close and its page open
                guard ProcessInfo.processInfo.environment["SNOWWAY_TAP_ALERT"] != nil else { return }
                try? await Task.sleep(for: .seconds(3))
                if let first = store.inbox.first { store.open(first) }
            }
            #endif
            .onChange(of: scenePhase) { _, phase in if phase == .active { Task { await store.load() } } }
            .sheet(isPresented: $adding) { AddResortAlert(store: store) }
            .sensoryFeedback(.selection, trigger: pass)
            .onReceive(NotificationCenter.default.publisher(for: .snowWayPassChanged)) { _ in pass = .saved }
        }
        .tint(.white)
    }

    // DEBUG screenshots of the Plus controls: SNOWWAY_DEMO_ALERTS=resorts puts the resort alerts first.
    private var resortsFirst: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.environment["SNOWWAY_DEMO_ALERTS"] == "resorts"
        #else
        return false
        #endif
    }

    @ViewBuilder private var loaded: some View {
        if resortsFirst { resortsCard }
        permissionCard
        if !store.inbox.isEmpty { recent }
        whatYouGet
        if !emailSaved {
            EmailSignup(placement: "alerts_tab", title: "The Powder Report by email", detail: "The same Thursday report in your inbox, with where to stay. Unsubscribe anytime.").padding(16).glassCard(22)
        }
        if !resortsFirst { resortsCard }
        if !crews.crews.isEmpty { crewsCard }
        passCard
        HomeAirportCard()
        AppIconChoice()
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
                        // Before iOS has asked, this leads straight to the system prompt: "Continue" (guideline 5.1.1(iv)).
                        Text(store.permission == .notDetermined ? "Continue" : "Turn on powder alerts")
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
            HStack(alignment: .firstTextBaseline) {
                SectionLabel("Recent alerts")
                Spacer()
                Button("Clear all") { clearing = true }
                    .font(.footnote.weight(.semibold)).foregroundStyle(Brand.label)
                    .confirmationDialog("Clear all recent alerts?", isPresented: $clearing, titleVisibility: .visible) {
                        Button("Clear all", role: .destructive) { withAnimation { store.remove(store.inbox, all: true) } }
                    } message: { Text("Your alert settings stay as they are.") }
            }
            ForEach(Array(store.inbox.prefix(8).enumerated()), id: \.element.id) { index, item in
                Button {
                    store.open(item)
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
                        if item.url != nil {
                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Brand.muted).padding(.top, 5)
                        }
                    }
                    .padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .contextMenu {
                    if item.url != nil { Button { store.open(item) } label: { Label("Open", systemImage: "arrow.up.right") } }
                    Button(role: .destructive) { withAnimation { store.remove([item]) } } label: { Label("Delete", systemImage: "trash") }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(store.fresh.contains(item.id) ? "New. " : "")\(item.title). \(item.body ?? "")")
                .accessibilityAction(named: "Delete") { store.remove([item]) }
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
                    VStack(alignment: .leading, spacing: 8) {
                        Text(alert.label).font(.body.weight(.semibold)).foregroundStyle(.white)
                        alertTuning(alert)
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
            Button {
                if NativeAlerts.canAddResortAlert || store.resorts.count < NativeAlerts.freeResortAlerts { adding = true }
                else { PlusStore.gate("alerts_limit"); plusFrom = "alerts_limit" } // a 4th resort: Plus follows every resort
            } label: {
                Label("Add a resort", systemImage: "plus.circle.fill").font(.body.weight(.semibold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 14)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16).padding(.top, 14)
        .glassCard(22)
    }

    // Plus on each resort: your own inches, and the 5 AM overnight total. Free shows them with a Plus badge.
    private func alertTuning(_ alert: NativeAlerts.Followed) -> some View {
        let inches = alert.thresholdInches ?? 6
        let overnight = alert.overnight ?? false
        return FlowLayout(spacing: 8, lineSpacing: 8) {
            Group {
                if plus.isActive {
                    Menu {
                        Picker("Alert me at", selection: Binding(get: { inches }, set: { v in Task { await store.update(alert, threshold: v) } })) {
                            ForEach([2, 4, 6, 8, 12, 18, 24], id: \.self) { Text("\($0)″ or more").tag($0) }
                        }
                    } label: { tuningPill("snowflake", "\(inches)″+ in 3 days", on: true, locked: false) }
                } else {
                    Button { PlusStore.gate("alerts_inches"); plusFrom = "alerts_inches" } label: { tuningPill("snowflake", "\(inches)″+ in 3 days", on: true, locked: true) }
                }
                Button {
                    if plus.isActive { Task { await store.update(alert, overnight: !overnight) } }
                    else { PlusStore.gate("alerts_overnight"); plusFrom = "alerts_overnight" }
                } label: { tuningPill("sunrise.fill", "5 AM overnight total", on: overnight && plus.isActive, locked: !plus.isActive) }
            }
            .buttonStyle(.plain)
        }
        .accessibilityElement(children: .contain)
    }

    private func tuningPill(_ symbol: String, _ text: String, on: Bool, locked: Bool) -> some View {
        HStack(spacing: 5) {
            Image(systemName: symbol).font(.caption.weight(.bold))
            Text(text).font(.caption.weight(.semibold))
            if locked {
                Text("PLUS").font(.system(size: 9, weight: .heavy)).foregroundStyle(Brand.ink)
                    .padding(.horizontal, 5).padding(.vertical, 2).background(Brand.snow, in: Capsule())
            }
        }
        .foregroundStyle(on ? Brand.ink : .white)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(on ? AnyShapeStyle(Brand.ice) : AnyShapeStyle(.white.opacity(0.08)), in: Capsule())
        .overlay(Capsule().strokeBorder(on ? .clear : .white.opacity(0.14)))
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
                // iOS doesn't promise this runs on the main thread.
                Task { @MainActor in
                    guard error == nil else { return }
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

// The home airport: where flight links start ("AUS to EGE"). Kept on the phone and mirrored into the website's own
// storage (localStorage homeAirport), so the resort pages' flight links agree with the native screens.
enum HomeAirport {
    struct Airport: Hashable, Identifiable {
        let code: String, city: String, region: String, lat: Double, lon: Double
        var id: String { code }
    }

    static let key = "snowway.homeAirport"

    // The same airports, in the same groups, as the website's picker (geolocation_controller.js).
    static let all: [Airport] = [
        .init(code: "LAX", city: "Los Angeles", region: "West Coast", lat: 33.9425, lon: -118.4081),
        .init(code: "SFO", city: "San Francisco", region: "West Coast", lat: 37.6213, lon: -122.3790),
        .init(code: "SEA", city: "Seattle", region: "West Coast", lat: 47.4502, lon: -122.3088),
        .init(code: "PDX", city: "Portland", region: "West Coast", lat: 45.5898, lon: -122.5951),
        .init(code: "SAN", city: "San Diego", region: "West Coast", lat: 32.7338, lon: -117.1933),
        .init(code: "OAK", city: "Oakland", region: "West Coast", lat: 37.7126, lon: -122.2197),
        .init(code: "SJC", city: "San Jose", region: "West Coast", lat: 37.3639, lon: -121.9289),
        .init(code: "SMF", city: "Sacramento", region: "West Coast", lat: 38.6954, lon: -121.5908),
        .init(code: "LAS", city: "Las Vegas", region: "West Coast", lat: 36.0840, lon: -115.1537),
        .init(code: "PHX", city: "Phoenix", region: "West Coast", lat: 33.4373, lon: -112.0078),
        .init(code: "DEN", city: "Denver", region: "Mountain", lat: 39.8561, lon: -104.6737),
        .init(code: "SLC", city: "Salt Lake City", region: "Mountain", lat: 40.7899, lon: -111.9791),
        .init(code: "ORD", city: "Chicago", region: "Midwest", lat: 41.9742, lon: -87.9073),
        .init(code: "MSP", city: "Minneapolis", region: "Midwest", lat: 44.8848, lon: -93.2223),
        .init(code: "DTW", city: "Detroit", region: "Midwest", lat: 42.2162, lon: -83.3554),
        .init(code: "DFW", city: "Dallas", region: "South", lat: 32.8998, lon: -97.0403),
        .init(code: "ATL", city: "Atlanta", region: "South", lat: 33.6407, lon: -84.4277),
        .init(code: "MIA", city: "Miami", region: "South", lat: 25.7959, lon: -80.2870),
        .init(code: "AUS", city: "Austin", region: "South", lat: 30.1975, lon: -97.6664),
        .init(code: "CLT", city: "Charlotte", region: "South", lat: 35.2140, lon: -80.9431),
        .init(code: "JFK", city: "New York", region: "East Coast", lat: 40.6413, lon: -73.7781),
        .init(code: "EWR", city: "Newark", region: "East Coast", lat: 40.6895, lon: -74.1745),
        .init(code: "BOS", city: "Boston", region: "East Coast", lat: 42.3656, lon: -71.0096),
        .init(code: "PHL", city: "Philadelphia", region: "East Coast", lat: 39.8744, lon: -75.2424),
        .init(code: "IAD", city: "Washington DC", region: "East Coast", lat: 38.9531, lon: -77.4565),
        .init(code: "YVR", city: "Vancouver", region: "Canada", lat: 49.1967, lon: -123.1815),
        .init(code: "YYC", city: "Calgary", region: "Canada", lat: 51.1215, lon: -114.0076),
        .init(code: "YEG", city: "Edmonton", region: "Canada", lat: 53.3097, lon: -113.5792)
    ]
    static let regions = ["West Coast", "Mountain", "Midwest", "South", "East Coast", "Canada"]

    static var saved: Airport? { UserDefaults.standard.string(forKey: key).flatMap(find) }
    static func find(_ code: String) -> Airport? { all.first { $0.code == code } }

    @MainActor static func save(_ airport: Airport, from: String) {
        UserDefaults.standard.set(airport.code, forKey: key)
        AppShell.current?.web.webView?.evaluateJavaScript("try{localStorage.setItem('homeAirport','\(airport.code)')}catch(e){}")
        Analytics.capture("home_airport_set", ["airport": airport.code, "from": from])
    }

    // One set on the website before 2.0 (or in a web page since): adopt it so the native screens agree.
    @MainActor static func adoptFromWeb() async {
        guard UserDefaults.standard.string(forKey: key) == nil,
              let code = try? await AppShell.current?.web.webView?.evaluateJavaScript("localStorage.getItem('homeAirport')") as? String,
              find(code) != nil else { return }
        UserDefaults.standard.set(code, forKey: key)
    }

    static func nearest(lat: Double, lon: Double) -> Airport {
        func miles(_ a: Airport) -> Double {
            let r = 3959.0, d = Double.pi / 180
            let dLat = (a.lat - lat) * d, dLon = (a.lon - lon) * d
            let h = sin(dLat / 2) * sin(dLat / 2) + cos(lat * d) * cos(a.lat * d) * sin(dLon / 2) * sin(dLon / 2)
            return 2 * r * atan2(sqrt(h), sqrt(1 - h))
        }
        return all.min { miles($0) < miles($1) }!
    }
}

struct HomeAirportCard: View {
    @AppStorage(HomeAirport.key) private var code = ""
    @State private var picking = false

    var body: some View {
        Button { picking = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "airplane.departure").font(.title3).foregroundStyle(.white).frame(width: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Home airport").font(.body.weight(.semibold)).foregroundStyle(.white)
                    Text("Flight links on resort screens start here").font(.footnote).foregroundStyle(Brand.label)
                }
                Spacer()
                Text(HomeAirport.find(code)?.code ?? "Choose").font(.body.weight(.semibold)).foregroundStyle(code.isEmpty ? Brand.label : .white)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Brand.muted)
            }
            .padding(16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .glassCard(22)
        .accessibilityLabel("Home airport, \(HomeAirport.find(code).map { "\($0.city), \($0.code)" } ?? "not set")")
        .accessibilityHint("Choose the airport flight links start from")
        .sheet(isPresented: $picking) { AirportPicker() }
        .task { await HomeAirport.adoptFromWeb() }
        #if DEBUG
        .task { if ProcessInfo.processInfo.environment["SNOWWAY_SHEET"] == "airport" { picking = true } } // screenshots
        #endif
    }
}

struct AirportPicker: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(HomeAirport.key) private var code = ""
    @State private var locating = false
    @State private var problem: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button { Task { await locate() } } label: {
                        HStack {
                            Label("Use my location", systemImage: "location.fill").foregroundStyle(.white)
                            Spacer()
                            if locating { ProgressView() }
                        }
                    }
                    .disabled(locating)
                } footer: {
                    if let problem { Text(problem).foregroundStyle(Brand.amber) }
                }
                ForEach(HomeAirport.regions, id: \.self) { region in
                    Section(region) {
                        ForEach(HomeAirport.all.filter { $0.region == region }) { a in
                            Button { pick(a, from: "list") } label: {
                                HStack {
                                    Text(a.city).foregroundStyle(.white)
                                    Spacer()
                                    Text(a.code).font(.body.weight(.semibold)).foregroundStyle(Brand.label).monospaced()
                                    if a.code == code { Image(systemName: "checkmark").font(.body.weight(.bold)).foregroundStyle(Brand.snow) }
                                }
                                .contentShape(Rectangle())
                            }
                            .accessibilityAddTraits(a.code == code ? .isSelected : [])
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Brand.ink)
            .navigationTitle("Home airport")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
            .sensoryFeedback(.selection, trigger: code)
        }
        .tint(.white)
        .preferredColorScheme(.dark)
        .presentationDetents([.medium, .large])
    }

    private func pick(_ a: HomeAirport.Airport, from: String) {
        code = a.code
        HomeAirport.save(a, from: from)
        dismiss()
    }

    private func locate() async {
        locating = true
        problem = nil
        defer { locating = false }
        do {
            let spot = try await OneShotLocation().get()
            pick(HomeAirport.nearest(lat: spot.coordinate.latitude, lon: spot.coordinate.longitude), from: "location")
        } catch {
            problem = "Couldn't find your location. Pick your airport below."
        }
    }
}
