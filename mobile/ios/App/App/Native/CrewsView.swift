import SwiftUI
import WebKit

struct CrewSummary: Codable, Identifiable {
    struct Member: Codable, Hashable { let name: String; let pass: String }
    struct Pick: Codable {
        let slug: String
        let name: String
        let region: String
        let next7DaysIn: Int
        let next3DaysIn: Int
        var dailyIn: [Double]?
        enum CodingKeys: String, CodingKey { case slug, name, region; case next7DaysIn = "next_7_days_in"; case next3DaysIn = "next_3_days_in"; case dailyIn = "daily_in" }
        init(from d: Decoder) throws { // a missing number is 0", not a blank Crew tab
            let c = try d.container(keyedBy: CodingKeys.self)
            slug = try c.decode(String.self, forKey: .slug); name = try c.decode(String.self, forKey: .name)
            region = (try? c.decode(String.self, forKey: .region)) ?? ""
            next7DaysIn = (try? c.decode(Int.self, forKey: .next7DaysIn)) ?? 0
            next3DaysIn = (try? c.decode(Int.self, forKey: .next3DaysIn)) ?? 0
            dailyIn = try? c.decode([Double].self, forKey: .dailyIn)
        }
    }
    struct NextTrip: Codable { let token: String; let resort: String; let dates: String; let countdown: String; let going: Int }
    let token: String
    let name: String
    let url: String
    let home: String?
    let members: [Member]
    let pick: Pick?
    var nextTrip: NextTrip?
    let inviteText: String

    var id: String { token }
    enum CodingKeys: String, CodingKey { case token, name, url, home, members, pick; case inviteText = "invite_text"; case nextTrip = "next_trip" }
}

@MainActor @Observable
final class CrewsStore {
    var crews: [CrewSummary] = []
    var loaded = false
    var failed = false // in a crew, but the list couldn't load and there's no saved copy

    // The crews from last time, on screen before the first frame; load() checks cookies and the server quietly.
    init() {
        if let saved = SavedCopy.read([CrewSummary].self, "crews") { crews = saved; loaded = true }
    }

    // The crews this phone is in: the web view keeps a crew_<token> cookie for each one.
    static func tokens() async -> [String] {
        let host = SnowWayAPI.base.host ?? "snowway.app"
        let cookies = await WKWebsiteDataStore.default().httpCookieStore.allCookies()
        var tokens = cookies.filter { $0.name.hasPrefix("crew_") && CrewPageStore.belongs($0, to: host) }
            .map { String($0.name.dropFirst(5)) }
        #if DEBUG
        if let demo = ProcessInfo.processInfo.environment["SNOWWAY_DEMO_CREWS"], !demo.isEmpty { tokens = demo.components(separatedBy: ",") } // screenshots
        #endif
        return Array(Set(tokens)).sorted()
    }

    func load() async {
        let tokens = await Self.tokens()
        guard !tokens.isEmpty else { crews = []; loaded = true; SavedCopy.write(Data("[]".utf8), as: "crews"); return }
        struct List: Decodable { let crews: [CrewSummary] }
        var parts = URLComponents(url: SnowWayAPI.base, resolvingAgainstBaseURL: false)!
        parts.path = "/api/app/crews"
        parts.queryItems = [URLQueryItem(name: "tokens", value: Array(Set(tokens)).sorted().joined(separator: ","))]
        let request = URLRequest(url: parts.url!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        if let data = try? await NativeAPI.fetch(request), let list = try? JSONDecoder().decode(List.self, from: data) {
            crews = list.crews
            failed = false
            if let saved = try? JSONEncoder().encode(list.crews) { SavedCopy.write(saved, as: "crews") }
        } else if crews.isEmpty {
            failed = true // never "Start a crew" just because the network failed
        }
        loaded = true
    }
}

// The Crew tab: your crews as cards (this week's pick, who's in), with sharing to the group chat up front.
struct CrewsView: View {
    @State private var creating = false
    @State private var scrolled = false
    @State private var store = CrewsStore()
    @State private var pasteMiss = false
    @State private var shareTick = 0

    var body: some View {
        ScrollView { VStack(spacing: 0) {
            TabTitle(title: "Crew", scrolled: $scrolled) {
                if !store.crews.isEmpty {
                    Button { creating = true } label: { Image(systemName: "plus").headerCircle() }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Start a crew")
                }
            }
            .readableColumn()
            VStack(spacing: 16) {
                if !store.loaded {
                    Color.clear.frame(height: 0).onAppear { Analytics.screen("crew") }
                    LoadingBlock(height: 230, radius: 24)
                    LoadingBlock(height: 230, radius: 24)
                } else if store.crews.isEmpty && store.failed {
                    WaitingForConnection(what: "your crews", rows: 2) { await store.load() }
                } else if store.crews.isEmpty {
                    empty
                } else {
                    ForEach(store.crews) { crew in CrewCard(crew: crew) }
                    Button { creating = true } label: {
                        Label("Start another crew", systemImage: "plus.circle.fill").font(.headline)
                    }
                    .padding(.top, 4)
                }
            }
            .padding([.horizontal, .bottom])
            .readableColumn()
        } }
        .sheet(isPresented: $creating) {
            NewCrewView { token in
                creating = false
                guard token != nil else { return }
                Task { try? await Task.sleep(for: .seconds(1.5)); await store.load() } // after the web view remembers it
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .snowWayNewCrew)) { _ in AppShell.pendingNewCrew = false; creating = true }
        .task { if AppShell.pendingNewCrew { AppShell.pendingNewCrew = false; creating = true } }
        .background(Brand.ink)
        .tabTitleBar("Crew", scrolled: scrolled)
        .tint(.white)
        .refreshable { await store.load() }
        .onAppear { Task { await store.load() } }
    }

    private var empty: some View {
        VStack(spacing: 18) {
            Image(systemName: "person.3.fill").font(.system(size: 54)).foregroundStyle(Brand.snow)
            Text("Where can your whole crew ski?").font(.title.weight(.heavy)).multilineTextAlignment(.center)
            Text("Make one link for the group chat. Everyone adds their pass, and SnowWay ranks the resorts you can all ski by this week's snow.")
                .font(.body).foregroundStyle(Brand.muted).multilineTextAlignment(.center)
            Button("Start a crew") { creating = true }
                .buttonStyle(PrimaryButtonStyle())
            // Got an invite: paste the copied link (from Safari's "Get it" or the text) and the crew opens.
            VStack(spacing: 6) {
                Text("Got a crew invite?").font(.subheadline).foregroundStyle(Brand.muted)
                PasteButton(payloadType: String.self) { strings in
                    let path = strings.lazy.compactMap(WelcomeView.invitePath).first
                    Task { @MainActor in
                        if let path { AppShell.route(path) } else { pasteMiss = true }
                    }
                }
                .tint(.white.opacity(0.16))
                .labelStyle(.titleAndIcon)
                if pasteMiss {
                    Text("No invite link copied. Tap the link in your texts instead.").font(.footnote).foregroundStyle(Brand.amber)
                }
            }
            .padding(.top, 4)
        }
        .padding(.top, 50)
    }
}

struct CrewCard: View {
    let crew: CrewSummary
    @State private var shared = 0
    @State private var landed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // A big storm on the crew's pick gets a little celebration.
    private var bigWeek: Bool { (crew.pick?.next7DaysIn ?? 0) >= 12 }
    private var mood: SkyMood {
        guard let p = crew.pick else { return .cloudy }
        return SkyMood.of(week: p.next7DaysIn, three: p.next3DaysIn, todaySnow: p.dailyIn?.first ?? 0, todaySky: nil)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button { AppShell.openCrew(crew.token) } label: {
                VStack(alignment: .leading, spacing: 14) {
                    // The name and faces on one line when they fit, else the faces under the whole name.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 10) {
                            Text(crew.name).font(.title2.weight(.bold)).foregroundStyle(.white).fixedSize()
                            Spacer(minLength: 8)
                            faces
                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Brand.label)
                        }
                        VStack(alignment: .leading, spacing: 8) {
                            Text(crew.name).font(.title2.weight(.bold)).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
                            faces
                        }
                    }
                    if let pick = crew.pick {
                        HStack(alignment: .lastTextBaseline) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(bigWeek ? "Storm on \(crew.home != nil ? "our mountain" : "this week's pick")" : (crew.home != nil ? "Our mountain" : "This week's pick"))
                                    .font(.caption.weight(.bold)).textCase(.uppercase).foregroundStyle(Brand.label)
                                Text(pick.name).font(.title3.weight(.bold)).foregroundStyle(.white)
                                Text(pick.region).font(.subheadline).foregroundStyle(Brand.label)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 0) {
                                Text(pick.next7DaysIn.inches)
                                    .font(.snowNumber(54))
                                    .foregroundStyle(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                                    .shadow(color: Brand.snow.opacity(bigWeek ? 0.5 : 0.3), radius: 16, y: 4)
                                    .scaleEffect(landed || !bigWeek ? 1 : 0.6)
                                    .opacity(landed || !bigWeek ? 1 : 0)
                                Text("next 7 days").font(.caption2.weight(.semibold)).foregroundStyle(Brand.label)
                            }
                        }
                        if let days = pick.dailyIn { SnowBars(values: days, height: 34, barWidth: 9) }
                    }
                }
                .contentShape(Rectangle()) // the whole card opens the crew, not just its text
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel("\(crew.name). \(crew.members.count) in. \(crew.pick.map { "Pick: \($0.name), \($0.next7DaysIn) inches this week." } ?? "")")
            .accessibilityHint("Opens the crew")
            if let trip = crew.nextTrip {
                Button { AppShell.openTrip(trip.token) } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "figure.skiing.downhill").foregroundStyle(Brand.ink)
                            .frame(width: 30, height: 30).background(.white, in: Circle())
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(trip.resort), \(trip.dates)").font(.subheadline.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                            Text("\(trip.countdown) · \(trip.going) in").font(.caption).foregroundStyle(Brand.label)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(Brand.label)
                    }
                    .padding(10)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Next trip: \(trip.resort), \(trip.dates), \(trip.going) in")
            }

            ShareLink(item: URL(string: crew.url) ?? URL(string: "https://snowway.app/crew/\(crew.token)")!, message: Text(crew.inviteText.replacingOccurrences(of: crew.url, with: "").trimmingCharacters(in: .whitespaces))) {
                Label(crew.members.count < 2 ? "Invite your crew" : "Share to group chat", systemImage: "message.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            .simultaneousGesture(TapGesture().onEnded { shared += 1; Analytics.capture("crew_share_tapped", ["from": "crew_card"]) })
            .sensoryFeedback(.success, trigger: shared)
        }
        .padding(18)
        .background {
            SkyBackground(mood: mood, height: 320)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.14)))
        .shadow(color: .black.opacity(0.35), radius: 20, y: 10)
        .snowPile(bigWeek ? 12 : 0, radius: 26, delay: 0.9)
        .sensoryFeedback(.impact(weight: .light), trigger: landed) { _, now in now && bigWeek }
        .onAppear {
            guard bigWeek, !landed else { return }
            if reduceMotion { landed = true } else {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.55).delay(0.15)) { landed = true }
            }
        }
    }

    // Everyone in the crew, as overlapping initials.
    private var faces: some View {
        HStack(spacing: -8) {
            ForEach(Array(crew.members.prefix(5).enumerated()), id: \.offset) { _, m in
                Text(String(m.name.prefix(1)).uppercased()).font(.caption.weight(.heavy)).foregroundStyle(Brand.ink)
                    .frame(width: 28, height: 28).background(Brand.ice, in: Circle())
                    .overlay(Circle().strokeBorder(Brand.ink.opacity(0.9), lineWidth: 2))
            }
            if crew.members.count > 5 {
                Text("+\(crew.members.count - 5)").font(.caption2.weight(.heavy)).foregroundStyle(.white)
                    .frame(width: 28, height: 28).background(.white.opacity(0.2), in: Circle())
            }
        }
        .dynamicTypeSize(.large) // fixed-size circles: the letters stay inside them at every text size
        .accessibilityHidden(true)
    }
}

// Cards sink a little under your finger.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}
