import SwiftUI

// MARK: - Analytics

// What people do on the native screens, sent to the same PostHog project as the website (the key is the public
// project key the website already ships). Never an email address or anything typed. Each install gets a random id;
// the web view gets it too (as app_install_id), so app and web events can be joined.
@MainActor
enum Analytics {
    private static let key = "phc_cxKYFUzslK5k1Ie8ULHQQSjS4SqFxKz20vfsXJmGpyn"
    private static let endpoint = URL(string: "https://us.i.posthog.com/i/v0/e/")!
    private static var onceKeys: Set<String> = []

    static var installId: String {
        if let id = UserDefaults.standard.string(forKey: "snowway.installId") { return id }
        let id = UUID().uuidString.lowercased()
        UserDefaults.standard.set(id, forKey: "snowway.installId")
        return id
    }

    static func capture(_ event: String, _ props: [String: Any] = [:]) {
        var properties = props
        properties["platform"] = "ios_native"
        properties["$os"] = "iOS"
        properties["$lib"] = "snowway-ios"
        properties["app_version"] = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        properties["pass"] = PassChoice.saved.rawValue
        properties["plus"] = UserDefaults.standard.bool(forKey: "snowway.plus") // every event splits by Plus vs free
        #if DEBUG
        // Test builds only print, so they never mix into the real numbers (SNOWWAY_ANALYTICS=1 sends for real).
        guard ProcessInfo.processInfo.environment["SNOWWAY_ANALYTICS"] != nil else {
            print("[analytics] \(event) \(properties.filter { !$0.key.hasPrefix("$") })")
            return
        }
        #endif
        let body: [String: Any] = ["api_key": key, "event": event, "distinct_id": installId, "properties": properties,
                                   "timestamp": ISO8601DateFormatter().string(from: .now)]
        guard let data = try? JSONSerialization.data(withJSONObject: body) else { return }
        var request = URLRequest(url: endpoint, timeoutInterval: 10)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = data
        Task.detached(priority: .utility) { _ = try? await URLSession.shared.data(for: request) }
    }

    // A screen opened (or an offer shown): once per screen per launch is plenty.
    static func once(_ event: String, _ props: [String: Any] = [:], key extra: String = "") {
        let k = event + extra
        guard !onceKeys.contains(k) else { return }
        onceKeys.insert(k)
        capture(event, props)
    }

    static func screen(_ name: String, _ props: [String: Any] = [:]) {
        capture("app_screen", props.merging(["screen": name]) { a, _ in a })
    }

    // Tags the website's own PostHog events in the app's web view with this install's id.
    static var webTag: String { "try{window.posthog&&posthog.register({app_install_id:'\(installId)',app_platform:'ios_native'})}catch(e){}" }
}

// MARK: - Email signup

// "The Thursday Powder Report", or a resort's storm alerts by email. Uses the website's signup (the same bot key,
// checks and welcome email). Once someone signs up, every other email offer in the app goes away.
struct EmailSignup: View {
    let placement: String           // where it was shown: alerts_tab, powder_list, resort_alert, ski_day, crew_page
    var resortId: Int? = nil
    var title = "The Thursday Powder Report"
    var detail = "The snowiest resorts of the week, in your inbox every Thursday. Unsubscribe anytime."
    var compact = false

    @AppStorage("snowway.emailSaved") private var saved = false
    @State private var email = ""
    @State private var key: String?
    @State private var keyAt = Date.distantPast
    @State private var sending = false
    @State private var problem: String?
    @State private var justSaved = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if justSaved {
                Label("You're in. Check your inbox for a welcome email.", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
            } else {
                if !compact {
                    Text(title).font(.headline).foregroundStyle(.white)
                }
                Text(detail).font(compact ? .footnote : .subheadline).foregroundStyle(Brand.label)
                HStack(spacing: 8) {
                    TextField("", text: $email, prompt: Text(verbatim: "you@email.com").foregroundStyle(Brand.muted))
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.go)
                        .focused($focused)
                        .onSubmit { submit() }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14).padding(.vertical, 11)
                        .background(.white.opacity(0.08), in: Capsule())
                        .overlay(Capsule().strokeBorder(.white.opacity(0.14)))
                        .accessibilityLabel("Email address")
                    Button { submit() } label: {
                        if sending { ProgressView().tint(Brand.ink) } else { Text("Sign up") }
                    }
                    .buttonStyle(PrimaryButtonStyle(compact: true))
                    .fixedSize()
                    .disabled(sending || !email.contains("@"))
                }
                if let problem { Text(problem).font(.footnote.weight(.semibold)).foregroundStyle(Brand.amber) }
            }
        }
        .animation(.snappy, value: justSaved)
        .sensoryFeedback(.success, trigger: justSaved) { _, now in now }
        .task {
            Analytics.once("email_offer_shown", ["placement": placement], key: placement)
            key = await Self.fetchKey()
            keyAt = .now
        }
    }

    private func submit() {
        let address = email.trimmingCharacters(in: .whitespaces)
        guard address.contains("@"), !sending else { return }
        sending = true
        problem = nil
        focused = false
        Analytics.capture("email_submitted", ["placement": placement, "resort_alert": resortId != nil])
        Task {
            if key == nil || keyAt < .now.addingTimeInterval(-86_400) {
                key = await Self.fetchKey()
                keyAt = .now
                try? await Task.sleep(for: .seconds(2.2)) // the server ignores signups faster than a person types
            }
            var ok = await Self.post(email: address, key: key, resortId: resortId, placement: placement)
            if ok == nil { // the server asked for a fresh key (old or too fast): get one, wait, try once more
                key = await Self.fetchKey()
                keyAt = .now
                try? await Task.sleep(for: .seconds(2.2))
                ok = await Self.post(email: address, key: key, resortId: resortId, placement: placement)
            }
            sending = false
            if ok == true {
                justSaved = true
                Analytics.capture("email_saved", ["placement": placement, "resort_alert": resortId != nil])
                try? await Task.sleep(for: .seconds(3))
                saved = true
            } else {
                problem = "That didn't go through. Check the address and try again."
            }
        }
    }

    private struct KeyReply: Decodable { let key: String }

    private static func fetchKey() async -> String? {
        try? await NativeAPI.get("/api/app/signup_key", [], as: KeyReply.self).key
    }

    // true: saved. false: a real failure. nil: the server wants a fresh key and a retry.
    private static func post(email: String, key: String?, resortId: Int?, placement: String) async -> Bool? {
        var parts = URLComponents(url: NativeAPI.base, resolvingAgainstBaseURL: false)!
        parts.path = "/subscribers"
        var items = [URLQueryItem(name: "subscriber[email]", value: email),
                     URLQueryItem(name: "subscriber[key]", value: key ?? ""),
                     URLQueryItem(name: "subscriber[first_touch][utm_source]", value: "ios_app"),
                     URLQueryItem(name: "subscriber[first_touch][utm_medium]", value: "app"),
                     URLQueryItem(name: "subscriber[first_touch][utm_campaign]", value: placement)] // which card it came from
        if let resortId { items.append(URLQueryItem(name: "subscriber[resort_id]", value: String(resortId))) }
        var form = URLComponents()
        form.queryItems = items
        var request = URLRequest(url: parts.url!, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("1", forHTTPHeaderField: "X-SnowWay-Native")
        // Marks the signup as from the iPhone app (the website reads this to set where people came from).
        request.setValue("SnowWay/2 (iPhone) SnowWayApp/1.0 (iOS) SnowWayTabs/1", forHTTPHeaderField: "User-Agent")
        request.httpBody = form.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B").data(using: .utf8)
        guard let (data, response) = try? await URLSession.shared.data(for: request) else { return false }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 409 { return nil }
        guard status == 200, let reply = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return false }
        return reply["saved"] as? Bool == true
    }
}

// The email card in the Powder list: shown until someone signs up or closes it.
struct PowderEmailCard: View {
    @AppStorage("snowway.emailSaved") private var saved = false
    @AppStorage("snowway.emailCardClosed") private var closed = false

    var body: some View {
        if !saved && !closed {
            EmailSignup(placement: "powder_list")
                .padding(18)
                .overlay(alignment: .topTrailing) {
                    Button {
                        closed = true
                        Analytics.capture("email_offer_closed", ["placement": "powder_list"])
                    } label: {
                        Image(systemName: "xmark").font(.footnote.weight(.bold)).foregroundStyle(Brand.label)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Close")
                }
                .glassCard(22)
                .padding(.horizontal)
        }
    }
}

// MARK: - Storm lodging

// "Storm peaks Tuesday. Rooms near Mt. Baker, Mon to Thu." The resort's places-to-stay page with the storm's
// dates already filled in, shown only when a storm is coming: when someone is deciding to go.
struct StormStayCard: View {
    let resort: String
    let stay: ResortForecast.StormStay
    let open: () -> Void

    private func day(_ s: String) -> Date { NativeAPI.dayFormatter.date(from: s) ?? .now }

    private var headline: String {
        let peak = day(stay.peak)
        let when = Calendar.current.isDateInToday(peak) ? "today" : Calendar.current.isDateInTomorrow(peak) ? "tomorrow" : peak.formatted(.dateTime.weekday(.wide))
        return "Storm peaks \(when)."
    }

    private var dates: String {
        let a = day(stay.checkin), b = day(stay.checkout)
        let first = Calendar.current.isDateInToday(a) ? "tonight" : a.formatted(.dateTime.weekday(.abbreviated))
        return "\(first) to \(b.formatted(.dateTime.weekday(.abbreviated)))"
    }

    var body: some View {
        Button(action: open) {
            HStack(spacing: 14) {
                Image(systemName: "bed.double.fill").font(.title3).foregroundStyle(Brand.ink)
                    .frame(width: 44, height: 44).background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(headline).font(.subheadline.weight(.bold)).foregroundStyle(.white)
                    Text("Rooms near \(resort), \(dates)").font(.subheadline).foregroundStyle(Brand.label)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(Brand.label)
            }
            .padding(14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .glassCard(20)
        .accessibilityLabel("\(headline) Rooms near \(resort), \(dates).")
        .accessibilityHint("Opens places to stay for the storm dates")
    }
}
