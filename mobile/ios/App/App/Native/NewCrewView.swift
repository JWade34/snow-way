import SwiftUI

// "Start a crew", native: a name, your first name, your pass, and (optional) the crew's home mountain. One button
// makes it, then the share sheet is right there to send the link to the group chat. The crew is remembered on this
// phone the same way as one made on the website (a one-time claim link the web view opens).
struct NewCrewView: View {
    let done: (String?) -> Void // the new crew's token, or nil if closed

    private struct Made: Decodable {
        let token: String
        let name: String
        let url: String
        let claimPath: String
        let inviteText: String
        enum CodingKeys: String, CodingKey { case token, name, url; case claimPath = "claim_path"; case inviteText = "invite_text" }
    }

    @State private var crewName = ""
    @State private var myName = ""
    @State private var pass = "none"
    @State private var home: PowderRow?
    @State private var homeQuery = ""
    @State private var homeResults: [PowderRow] = []
    @State private var working = false
    @State private var problem: String?
    @State private var made: Made?
    @FocusState private var field: Field?
    private enum Field { case crew, me, home }

    private let passes: [(String, String)] = [("epic", "Epic"), ("ikon", "Ikon"), ("indy", "Indy"), ("mountain_collective", "Mountain Collective"), ("none", "No pass")]

    var body: some View {
        NavigationStack {
            ScrollView {
                if let made { ready(made) } else { form }
            }
            .scrollDismissesKeyboard(.interactively)
            .background { SkyBackground(mood: .snowing, height: 420).ignoresSafeArea() }
            .navigationTitle(made == nil ? "Start a crew" : "")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(made == nil ? "Cancel" : "Done") { done(made?.token) }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if made == nil {
                    Button { create() } label: {
                        HStack(spacing: 8) {
                            if working { ProgressView().tint(Brand.ink) }
                            Text("Create crew")
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(working || crewName.trimmingCharacters(in: .whitespaces).isEmpty || myName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .padding(.horizontal).padding(.vertical, 10)
                    .readableColumn(560)
                }
            }
            .task(id: homeQuery) { await search() }
            .onAppear { Analytics.screen("new_crew") }
            #if DEBUG
            .task { // screenshots: SNOWWAY_DEMO_NEWCREW=1 fills the form and makes a test crew
                guard ProcessInfo.processInfo.environment["SNOWWAY_DEMO_NEWCREW"] != nil, made == nil else { return }
                crewName = "Test Dawn Patrol"; myName = "Sam"; pass = "ikon"
                try? await Task.sleep(for: .seconds(1))
                create()
            }
            #endif
        }
        .tint(.white)
        .preferredColorScheme(.dark)
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("One link for the group chat. Everyone adds their pass, and SnowWay ranks the resorts you can all ski by this week's snow.")
                .font(.subheadline).foregroundStyle(Brand.label)

            labeled("Crew name") {
                textBox("Dawn Patrol", text: $crewName, field: .crew).submitLabel(.next).onSubmit { field = .me }
            }
            labeled("Your first name") {
                textBox("Sam", text: $myName, field: .me).textContentType(.givenName).submitLabel(.done)
            }
            labeled("Your pass") {
                FlowLayout(spacing: 8, lineSpacing: 8) {
                    ForEach(passes, id: \.0) { key, label in
                        let on = pass == key
                        Button { withAnimation(.snappy) { pass = key } } label: {
                            Text(label).font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14).padding(.vertical, 8)
                                .foregroundStyle(on ? Brand.ink : .white)
                                .background(on ? Color.white : Color.white.opacity(0.08), in: Capsule())
                                .overlay(Capsule().strokeBorder(on ? .clear : .white.opacity(0.12)))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .sensoryFeedback(.selection, trigger: pass)
            }
            labeled("Home mountain (optional)") {
                if let home {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(home.name).font(.body.weight(.semibold)).foregroundStyle(.white)
                            Text(home.region).font(.footnote).foregroundStyle(Brand.label)
                        }
                        Spacer()
                        Button("Change") { self.home = nil; homeQuery = ""; field = .home }.font(.subheadline.weight(.semibold))
                    }
                    .padding(14).glassCard(16)
                } else {
                    textBox("Search resorts", text: $homeQuery, field: .home)
                    ForEach(homeResults.prefix(5)) { row in
                        Button {
                            home = row
                            homeQuery = ""
                            field = nil
                        } label: {
                            HStack {
                                Text(row.name).foregroundStyle(.white)
                                Spacer()
                                Text(row.region).font(.footnote).foregroundStyle(Brand.label)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if let problem { Text(problem).font(.footnote.weight(.semibold)).foregroundStyle(Brand.amber) }
        }
        .padding()
        .padding(.bottom, 20)
        .readableColumn(560)
    }

    // Made: the link and the share sheet, right there.
    private func ready(_ m: Made) -> some View {
        VStack(spacing: 18) {
            Image(systemName: "person.3.fill").font(.system(size: 46)).foregroundStyle(.white)
                .symbolEffect(.bounce, value: m.token)
                .padding(.top, 40)
            Text("\(m.name) is ready").font(.largeTitle.weight(.heavy)).multilineTextAlignment(.center)
            Text("Send the link to your group chat. Friends add their name and pass, no app or account needed.")
                .font(.title3).foregroundStyle(Brand.label).multilineTextAlignment(.center)
            ShareLink(item: URL(string: m.url) ?? URL(string: "https://snowway.app/crew/\(m.token)")!, message: Text(m.inviteText.replacingOccurrences(of: m.url, with: "").trimmingCharacters(in: .whitespaces))) {
                Label("Share to group chat", systemImage: "message.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            .simultaneousGesture(TapGesture().onEnded { Analytics.capture("crew_share_tapped", ["from": "new_crew"]) })
            Button("Open the crew page") {
                done(m.token)
                AppShell.route("/crew/\(m.token)")
            }
            .font(.subheadline.weight(.semibold))
        }
        .padding()
        .readableColumn(520)
        .sensoryFeedback(.success, trigger: m.token)
    }

    private func labeled<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.caption.weight(.bold)).textCase(.uppercase).foregroundStyle(Brand.label)
            content()
        }
    }

    private func textBox(_ prompt: String, text: Binding<String>, field f: Field) -> some View {
        TextField("", text: text, prompt: Text(verbatim: prompt).foregroundStyle(Brand.muted))
            .focused($field, equals: f)
            .font(.body)
            .foregroundStyle(.white)
            .padding(.horizontal, 16).padding(.vertical, 13)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.white.opacity(0.14)))
    }

    private func search() async {
        let q = homeQuery.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2 else { homeResults = []; return }
        try? await Task.sleep(for: .milliseconds(250))
        guard !Task.isCancelled else { return }
        homeResults = (try? await NativeAPI.search(q)) ?? []
    }

    private func create() {
        guard !working else { return }
        let tapKey = UUID().uuidString // one per tap: a repeat gets back the crew it already made
        working = true
        problem = nil
        field = nil
        Task {
            var parts = URLComponents(url: NativeAPI.base, resolvingAgainstBaseURL: false)!
            parts.path = "/crew"
            var form = URLComponents()
            form.queryItems = [URLQueryItem(name: "name", value: crewName), URLQueryItem(name: "member_name", value: myName),
                               URLQueryItem(name: "pass", value: pass), URLQueryItem(name: "idem", value: tapKey)] + (home.map { [URLQueryItem(name: "resort_slug", value: $0.slug)] } ?? [])
            var request = URLRequest(url: parts.url!, timeoutInterval: 15)
            request.httpMethod = "POST"
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.setValue("1", forHTTPHeaderField: "X-SnowWay-Native")
            request.setValue("SnowWay/2 (iPhone) SnowWayApp/1.0 (iOS) SnowWayTabs/1", forHTTPHeaderField: "User-Agent")
            request.httpBody = form.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B").data(using: .utf8)
            await CrewPageStore.addCrewCookies(to: &request) // so a double tap gets back the crew it just made
            let result = try? await URLSession.shared.data(for: request)
            if let http = result?.1 as? HTTPURLResponse { await NativeAPI.adoptCookies(from: http) } // the crew is on the phone now
            working = false
            guard let (data, response) = result, (response as? HTTPURLResponse)?.statusCode == 200,
                  let m = try? JSONDecoder().decode(Made.self, from: data) else {
                problem = "That didn't go through. Check your connection and try again."
                return
            }
            // Remember the crew on this phone (the web view keeps crews the same way the website does).
            AppShell.rememberCrew(claimPath: m.claimPath)
            Analytics.capture("crew_created", ["from": "native", "pass": pass, "home": home?.slug ?? ""])
            // Notifications already on: this crew's storm alerts are on too (switch off on the Alerts tab).
            if NativeAlerts.token != nil, await NativeAlerts.permission() == .authorized {
                _ = await NativeAlerts.enable(resortId: nil, crewToken: m.token)
            }
            withAnimation(.snappy) { made = m }
        }
    }
}
