import SwiftUI
import WebKit

struct CrewSummary: Decodable, Identifiable {
    struct Member: Decodable, Hashable { let name: String; let pass: String }
    struct Pick: Decodable {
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

    // The crews this phone is in: the web view keeps a crew_<token> cookie for each one.
    func load() async {
        let host = SnowWayAPI.base.host ?? "snowway.app"
        let cookies = await WKWebsiteDataStore.default().httpCookieStore.allCookies()
        var tokens = cookies.filter { $0.name.hasPrefix("crew_") && host.hasSuffix($0.domain.trimmingCharacters(in: CharacterSet(charactersIn: "."))) }
            .map { String($0.name.dropFirst(5)) }
        #if DEBUG
        if let demo = ProcessInfo.processInfo.environment["SNOWWAY_DEMO_CREWS"] { tokens = demo.components(separatedBy: ",") } // screenshots
        #endif
        guard !tokens.isEmpty else { crews = []; loaded = true; return }
        struct List: Decodable { let crews: [CrewSummary] }
        var parts = URLComponents(url: SnowWayAPI.base, resolvingAgainstBaseURL: false)!
        parts.path = "/api/app/crews"
        parts.queryItems = [URLQueryItem(name: "tokens", value: Array(Set(tokens)).sorted().joined(separator: ","))]
        if let (data, _) = try? await URLSession.shared.data(from: parts.url!), let list = try? JSONDecoder().decode(List.self, from: data) {
            crews = list.crews
        }
        loaded = true
    }
}

// The Crew tab: your crews as cards (this week's pick, who's in), with sharing to the group chat up front.
struct CrewsView: View {
    @State private var store = CrewsStore()
    @State private var pasteMiss = false
    @State private var shareTick = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if !store.loaded {
                    ProgressView().controlSize(.large).padding(.top, 100)
                } else if store.crews.isEmpty {
                    empty
                } else {
                    ForEach(store.crews) { crew in CrewCard(crew: crew) }
                    Button { AppShell.openWeb("/crew/new") } label: {
                        Label("Start another crew", systemImage: "plus.circle.fill").font(.headline)
                    }
                    .padding(.top, 4)
                }
            }
            .padding()
        }
        .background(Brand.ink)
        .tint(Brand.snow)
        .refreshable { await store.load() }
        .onAppear { Task { await store.load() } }
    }

    private var empty: some View {
        VStack(spacing: 18) {
            Image(systemName: "person.3.fill").font(.system(size: 54)).foregroundStyle(Brand.snow)
            Text("Where can your whole crew ski?").font(.title.weight(.heavy)).multilineTextAlignment(.center)
            Text("Make one link for the group chat. Everyone adds their pass, and SnowWay ranks the resorts you can all ski by this week's snow.")
                .font(.body).foregroundStyle(Brand.muted).multilineTextAlignment(.center)
            Button { AppShell.openWeb("/crew/new") } label: {
                Text("Start a crew").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent).tint(Brand.snow).foregroundStyle(Brand.ink).clipShape(Capsule())
            // Got an invite: paste the copied link (from Safari's "Get it" or the text) and the crew opens.
            VStack(spacing: 6) {
                Text("Got a crew invite?").font(.subheadline).foregroundStyle(Brand.muted)
                PasteButton(payloadType: String.self) { strings in
                    let path = strings.lazy.compactMap(WelcomeView.crewPath).first
                    Task { @MainActor in
                        if let path { AppShell.route(path) } else { pasteMiss = true }
                    }
                }
                .tint(Brand.card)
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

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button { AppShell.openWeb("/crew/\(crew.token)") } label: {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(crew.name).font(.title2.weight(.bold)).foregroundStyle(.white)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(Brand.muted)
                    }
                    if let pick = crew.pick {
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(crew.home != nil ? "Our mountain" : "This week's pick").font(.caption.weight(.bold)).textCase(.uppercase).foregroundStyle(Brand.amber)
                                Text(pick.name).font(.headline).foregroundStyle(.white)
                                Text(pick.region).font(.subheadline).foregroundStyle(Brand.muted)
                            }
                            Spacer()
                            Text(pick.next7DaysIn.inches)
                                .font(.snowNumber(44))
                                .foregroundStyle(LinearGradient(colors: [Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                        }
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(crew.members, id: \.self) { m in
                                Text("\(m.name) · \(m.pass)").font(.caption.weight(.semibold))
                                    .padding(.horizontal, 10).padding(.vertical, 6)
                                    .background(Brand.ink.opacity(0.6), in: Capsule())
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
                Label("Share to group chat", systemImage: "message.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent).tint(Brand.snow).foregroundStyle(Brand.ink)
            .simultaneousGesture(TapGesture().onEnded { shared += 1 })
            .sensoryFeedback(.success, trigger: shared)
        }
        .padding(18)
        .background(Brand.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Brand.line))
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
