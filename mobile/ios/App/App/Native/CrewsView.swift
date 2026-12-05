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
        enum CodingKeys: String, CodingKey { case slug, name, region; case next7DaysIn = "next_7_days_in"; case next3DaysIn = "next_3_days_in" }
    }
    let token: String
    let name: String
    let url: String
    let home: String?
    let members: [Member]
    let pick: Pick?
    let inviteText: String

    var id: String { token }
    enum CodingKeys: String, CodingKey { case token, name, url, home, members, pick; case inviteText = "invite_text" }
}

@MainActor @Observable
final class CrewsStore {
    var crews: [CrewSummary] = []
    var loaded = false

    // The crews from last time, on screen before the first frame; load() checks cookies and the server quietly.
    init() {
        if let saved = SavedCopy.read([CrewSummary].self, "crews") { crews = saved; loaded = true }
    }

    // The crews this phone is in: the web view keeps a crew_<token> cookie for each one.
    func load() async {
        let host = SnowWayAPI.base.host ?? "snowway.app"
        let cookies = await WKWebsiteDataStore.default().httpCookieStore.allCookies()
        var tokens = cookies.filter { $0.name.hasPrefix("crew_") && host.hasSuffix($0.domain.trimmingCharacters(in: CharacterSet(charactersIn: "."))) }
            .map { String($0.name.dropFirst(5)) }
        #if DEBUG
        if let demo = ProcessInfo.processInfo.environment["SNOWWAY_DEMO_CREWS"] { tokens = demo.components(separatedBy: ",") } // screenshots
        #endif
        guard !tokens.isEmpty else { crews = []; loaded = true; SavedCopy.write(Data("[]".utf8), as: "crews"); return }
        struct List: Decodable { let crews: [CrewSummary] }
        var parts = URLComponents(url: SnowWayAPI.base, resolvingAgainstBaseURL: false)!
        parts.path = "/api/app/crews"
        parts.queryItems = [URLQueryItem(name: "tokens", value: Array(Set(tokens)).sorted().joined(separator: ","))]
        if let (data, _) = try? await URLSession.shared.data(from: parts.url!), let list = try? JSONDecoder().decode(List.self, from: data) {
            crews = list.crews
            if let saved = try? JSONEncoder().encode(list.crews) { SavedCopy.write(saved, as: "crews") }
        }
        loaded = true
    }
}

// The Crew tab: your crews as cards (this week's pick, who's in), with sharing to the group chat up front.
struct CrewsView: View {
    @State private var creating = false
    @State private var store = CrewsStore()
    @State private var pasteMiss = false
    @State private var shareTick = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if !store.loaded {
                    Color.clear.frame(height: 0).onAppear { Analytics.screen("crew") }
                    LoadingBlock(height: 230, radius: 24)
                    LoadingBlock(height: 230, radius: 24)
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
            .padding()
            .readableColumn()
        }
        .sheet(isPresented: $creating) {
            NewCrewView { token in
                creating = false
                guard token != nil else { return }
                Task { try? await Task.sleep(for: .seconds(1.5)); await store.load() } // after the web view remembers it
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .snowWayNewCrew)) { _ in creating = true }
        .background(Brand.ink)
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
                    let path = strings.lazy.compactMap(WelcomeView.crewPath).first
                    Task { @MainActor in
                        if let path { AppShell.route(path) } else { pasteMiss = true }
                    }
                }
                .tint(.white.opacity(0.16))
                .labelStyle(.titleAndIcon)
                if pasteMiss {
                    Text("No crew link copied. Tap the link in your texts instead.").font(.footnote).foregroundStyle(Brand.amber)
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

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button { AppShell.openWeb("/crew/\(crew.token)") } label: {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(crew.name).font(.title2.weight(.bold)).foregroundStyle(.white)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(Brand.label)
                    }
                    if let pick = crew.pick {
                        HStack(alignment: .lastTextBaseline) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(bigWeek ? "Storm on \(crew.home != nil ? "our mountain" : "this week's pick")" : (crew.home != nil ? "Our mountain" : "This week's pick"))
                                    .font(.caption.weight(.bold)).textCase(.uppercase).foregroundStyle(Brand.label)
                                Text(pick.name).font(.headline).foregroundStyle(.white)
                                Text(pick.region).font(.subheadline).foregroundStyle(Brand.label)
                            }
                            Spacer()
                            Text(pick.next7DaysIn.inches)
                                .font(.snowNumber(50))
                                .foregroundStyle(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                                .shadow(color: Brand.snow.opacity(bigWeek ? 0.5 : 0.25), radius: 16, y: 4)
                                .scaleEffect(landed || !bigWeek ? 1 : 0.6)
                                .opacity(landed || !bigWeek ? 1 : 0)
                        }
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(crew.members, id: \.self) { m in
                                Text("\(m.name) · \(m.pass)").font(.caption.weight(.semibold))
                                    .padding(.horizontal, 10).padding(.vertical, 6)
                                    .background(.white.opacity(0.1), in: Capsule())
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                }
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel("\(crew.name). \(crew.members.count) in. \(crew.pick.map { "Pick: \($0.name), \($0.next7DaysIn) inches this week." } ?? "")")
            .accessibilityHint("Opens the crew")

            ShareLink(item: URL(string: crew.url)!, message: Text(crew.inviteText.replacingOccurrences(of: crew.url, with: "").trimmingCharacters(in: .whitespaces))) {
                Label("Share to group chat", systemImage: "message.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            .simultaneousGesture(TapGesture().onEnded { shared += 1 })
            .sensoryFeedback(.success, trigger: shared)
        }
        .padding(18)
        .background {
            if bigWeek && !reduceMotion {
                Snowfall(density: 30).opacity(0.5).clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            }
        }
        .glassCard(26)
        .snowPile(bigWeek ? 12 : 0, radius: 26, delay: 0.9)
        .sensoryFeedback(.impact(weight: .light), trigger: landed) { _, now in now && bigWeek }
        .onAppear {
            guard bigWeek, !landed else { return }
            if reduceMotion { landed = true } else {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.55).delay(0.15)) { landed = true }
            }
        }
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
