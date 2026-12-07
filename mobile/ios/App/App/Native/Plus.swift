import UserNotifications
import PhotosUI
import StoreKit
import SwiftUI

// SnowWay Plus: yearly (a 7-day free trial, sold at a founding price), a founding lifetime unlock, and a Trip Pass
// (7 days of Plus, a non-renewing purchase, so StoreKit keeps it and restores it on a new phone). No monthly: most
// people ski one trip a year, and a month at a time was the cheapest way to cover one trip.
// StoreKit 2 decides who has Plus, on the phone; nothing free today ever moves behind it.
// Product ids must match App Store Connect (and App/Plus.storekit, which Xcode uses for test purchases on Run).
@MainActor @Observable
final class PlusStore {
    static let shared = PlusStore()
    static let groupID = "21771234" // the subscription group id from App Store Connect (and Plus.storekit)
    static let monthly = "app.snowway.plus.monthly" // not sold; still honored if one ever exists
    static let yearly = "app.snowway.plus.annual"
    static let lifetime = "app.snowway.plus.lifetime"
    static let tripPass = "app.snowway.plus.trippass"
    static let tripPassLength: TimeInterval = 7 * 24 * 3600

    private(set) var isActive = UserDefaults.standard.bool(forKey: "snowway.plus") // last known, so it shows at once
    private(set) var lifetimeProduct: Product?
    private(set) var tripPassProduct: Product?
    private(set) var yearlyProduct: Product?
    private(set) var activePlan: String? // "monthly", "yearly", "lifetime" or "trip"
    private(set) var tripPassEnds: Date?
    // Trip Passes bought on this phone: the second one shows what the whole year costs.
    var tripPassesBought: Int { UserDefaults.standard.integer(forKey: "snowway.plus.trippasses") }
    private var expiry: Task<Void, Never>?
    private var updates: Task<Void, Never>?

    private init() {
        #if DEBUG
        if ProcessInfo.processInfo.environment["SNOWWAY_PLUS"] == "1" { isActive = true; activePlan = "yearly"; return } // screenshots
        #endif
        updates = Task { [weak self] in
            for await result in Transaction.updates { // renewals, refunds, purchases made on another device
                if case .verified(let t) = result { await t.finish() }
                await self?.refresh()
            }
        }
        Task { await refresh(); await loadProducts() }
    }

    // Who has Plus right now: any current, verified, unrevoked entitlement.
    func refresh() async {
        var plan: String?
        var passEnds: Date?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let t) = result, t.revocationDate == nil else { continue }
            switch t.productID {
            case Self.lifetime: plan = "lifetime"
            case Self.yearly where plan != "lifetime": plan = "yearly"
            case Self.monthly where plan == nil || plan == "trip": plan = "monthly"
            case Self.tripPass: // StoreKit never expires a non-renewing purchase; the 7 days are ours to count
                let ends = t.purchaseDate.addingTimeInterval(Self.tripPassLength)
                if ends > .now, ends > (passEnds ?? .distantPast) { passEnds = ends }
            default: break
            }
        }
        if plan == nil, passEnds != nil { plan = "trip" }
        tripPassEnds = plan == "trip" ? passEnds : nil
        expiry?.cancel()
        if let ends = tripPassEnds { // check again the moment the pass runs out
            expiry = Task { [weak self] in
                try? await Task.sleep(for: .seconds(max(1, ends.timeIntervalSinceNow + 1)))
                if !Task.isCancelled { await self?.refresh() }
            }
        }
        let was = isActive
        activePlan = plan
        isActive = plan != nil
        UserDefaults.standard.set(isActive, forKey: "snowway.plus")
        if isActive != was {
            // On the person too, so any PostHog chart can split Plus vs free.
            Analytics.capture(isActive ? "plus_active" : "plus_ended",
                              ["plan": plan ?? "", "$set": ["plus": isActive, "plus_plan": plan ?? "none"]])
        }
    }

    func loadProducts() async {
        let products = (try? await Product.products(for: [Self.lifetime, Self.tripPass, Self.yearly])) ?? []
        lifetimeProduct = products.first { $0.id == Self.lifetime }
        tripPassProduct = products.first { $0.id == Self.tripPass }
        yearlyProduct = products.first { $0.id == Self.yearly }
    }

    func buyTripPass() async -> Bool {
        guard let product = tripPassProduct else { return false }
        Analytics.capture("plus_purchase_started", ["plan": "trip"])
        let result = try? await product.purchase(options: Self.purchaseOptions)
        Analytics.capture("plus_purchase_result", ["plan": "trip", "result": Self.describe(result)])
        guard case .success(.verified(let t)) = result else { return false }
        await t.finish()
        UserDefaults.standard.set(tripPassesBought + 1, forKey: "snowway.plus.trippasses")
        await refresh()
        Analytics.capture("plus_purchased", ["plan": "trip", "passes": tripPassesBought,
                                             "price": NSDecimalNumber(decimal: product.price).doubleValue,
                                             "currency": product.priceFormatStyle.currencyCode])
        return true
    }

    func buyLifetime() async -> Bool {
        guard let product = lifetimeProduct else { return false }
        Analytics.capture("plus_purchase_started", ["plan": "lifetime"])
        let result = try? await product.purchase(options: Self.purchaseOptions)
        Analytics.capture("plus_purchase_result", ["plan": "lifetime", "result": Self.describe(result)])
        guard case .success(.verified(let t)) = result else { return false }
        await t.finish()
        await refresh()
        Analytics.capture("plus_purchased", ["plan": "lifetime"])
        return true
    }

    func restore() async {
        try? await AppStore.sync()
        await refresh()
        Analytics.capture("plus_restore", ["found": isActive])
    }

    // Ties each purchase to this install, so Apple's server notices (renewals, cancels, refunds) reach the same
    // PostHog person as the app's own events.
    static var purchaseOptions: Set<Product.PurchaseOption> {
        UUID(uuidString: Analytics.installId).map { [.appAccountToken($0)] } ?? []
    }

    static func describe(_ r: Product.PurchaseResult?) -> String {
        switch r {
        case .success(.verified): "success"
        case .success(.unverified): "unverified"
        case .userCancelled: "cancelled"
        case .pending: "pending"
        case .none: "failed"
        @unknown default: "other"
        }
    }

    // Someone reached for something Plus does: the gate, before the sheet opens.
    static func gate(_ name: String) { Analytics.capture("plus_gate_hit", ["gate": name]) }
}

// What Plus adds, in one place: the subscribe sheet and the profile card both read it.
enum PlusFeatures {
    // Only what's live in this build.
    static let list: [(String, String, String)] = [
        ("bell.badge.fill", "Alerts for every mountain", "Follow as many resorts as you like (free covers 3)."),
        ("slider.horizontal.3", "Your own threshold", "Pick the inches that get you up: 2 to 24, per resort."),
        ("sunrise.fill", "The 5 AM powder call", "A text at 5 AM when snow piled up overnight at your mountain."),
        ("clock.fill", "Two weeks, hour by hour", "Every 3 hours for 14 days at mid-mountain (free shows 3 days)."),
        ("figure.skiing.downhill", "Every ski day, every season", "Your whole logbook, kept for good (free keeps your last 7 days)."),
    ]
}

// The subscribe sheet. Research (docs/plans/plus-purchase-flow.md): a headline that fits why you came, an honest
// 3-step trial timeline, yearly first, and Apple's own sheet for prices and terms. After a purchase it turns into the
// welcome: a short snow burst, what you just unlocked, and one next step.
struct PlusSheet: View {
    let from: String
    @State private var plus = PlusStore.shared
    @State private var buying = false
    @State private var welcomed = false
    @State private var purchased = false
    @State private var boughtTripPass = false
    @State private var opened = Date.now
    @Environment(\.dismiss) private var dismiss

    // The headline matches the moment that opened the sheet.
    private var headline: String {
        switch from {
        case _ where from.hasPrefix("alerts"): "Get the 5 AM call for every mountain"
        case "season": "Your season, run by run"
        case "health": "See your heart on every run"
        case _ where from.hasPrefix("forecast"): "Two weeks, hour by hour"
        default: "Go deeper on every storm"
        }
    }

    var body: some View {
        if welcomed {
            PlusWelcome(from: from, tripPass: boughtTripPass, done: { dismiss() },
                        seeYear: { boughtTripPass = false; withAnimation(.snappy) { welcomed = false } })
        } else {
            store
        }
    }

    private var store: some View {
        SubscriptionStoreView(groupID: PlusStore.groupID) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 8) {
                        Image(systemName: "snowflake").font(.headline.weight(.bold)).foregroundStyle(Brand.snow)
                        Text("SnowWay Plus").font(.headline.weight(.heavy)).foregroundStyle(Brand.snow).textCase(.uppercase)
                    }
                    Text(headline).font(.largeTitle.weight(.heavy)).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
                    PlusCompare()
                    Text("A whole season of Plus costs less than one lift ticket.")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Brand.ice)
                    // Launch price: say so now, so a later raise is expected, and keep it for everyone who joined.
                    Label("Founding price. Join this season and your price stays the same when it goes up.", systemImage: "star.fill")
                        .font(.footnote.weight(.semibold)).foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    // The honest timeline: no surprise charge (fewer refunds, more trust).
                    VStack(alignment: .leading, spacing: 0) {
                        step("lock.open.fill", "Today", "Everything in Plus unlocks.", last: false)
                        step("bell.fill", "Day 5", "We remind you the trial is ending.", last: false)
                        step("checkmark.seal.fill", "Day 7", "Your plan starts. Cancel anytime before, in Settings.", last: true)
                    }
                    .padding(16)
                    .glassCard(20)
                    Text("Everything free in SnowWay stays free.").font(.footnote).foregroundStyle(Brand.muted)
                }
                .padding(.horizontal, 22).padding(.top, 28)
                .frame(maxWidth: 560, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .background { SkyBackground(mood: .snowing, height: 420).ignoresSafeArea() }
        }
        .subscriptionStoreControlStyle(.prominentPicker)
        .subscriptionStoreButtonLabel(.multiline)
        .storeButton(.visible, for: .restorePurchases)
        .storeButton(.visible, for: .cancellation)
        .subscriptionStorePolicyDestination(url: NativeAPI.page("/terms"), for: .termsOfService)
        .subscriptionStorePolicyDestination(url: NativeAPI.page("/privacy"), for: .privacyPolicy)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 4) {
                // Just this trip: 7 days of everything in Plus, no subscription, nothing to cancel.
                if let pass = plus.tripPassProduct, !plus.isActive || plus.activePlan == "trip" {
                    Button {
                        buying = true
                        Task {
                            if await plus.buyTripPass() { purchased = true; boughtTripPass = true; withAnimation(.snappy) { welcomed = true } }
                            buying = false
                        }
                    } label: {
                        Text("Just this trip: 7 days for \(pass.displayPrice), no subscription").font(.footnote.weight(.semibold))
                    }
                    .disabled(buying)
                }
                if let life = plus.lifetimeProduct, !plus.isActive {
                    Button {
                        buying = true
                        Task {
                            if await plus.buyLifetime() { purchased = true; withAnimation(.snappy) { welcomed = true } }
                            buying = false
                        }
                    } label: {
                        Text("Founding lifetime: \(life.displayPrice), one time").font(.footnote.weight(.semibold))
                    }
                    .disabled(buying)
                }
            }
            .tint(.white)
            .padding(.bottom, 6)
        }
        .inAppPurchaseOptions { _ in PlusStore.purchaseOptions }
        .onInAppPurchaseStart { product in
            Analytics.capture("plus_purchase_started", ["from": from, "plan": product.id])
        }
        .onInAppPurchaseCompletion { product, result in
            let outcome: Product.PurchaseResult? = try? result.get()
            Analytics.capture("plus_purchase_result", ["from": from, "plan": product.id, "result": PlusStore.describe(outcome)])
            if case .success(.success(let verification)) = result {
                await plus.refresh()
                var trial = false
                if case .verified(let t) = verification, t.offerType == .introductory { // a free trial started
                    trial = true
                    PlusReminder.schedule(trialEnds: t.expirationDate)
                    Analytics.capture("trial_started", ["from": from, "plan": product.id])
                }
                purchased = true
                Analytics.capture("plus_purchased", ["from": from, "plan": product.id, "trial": trial,
                                                     "price": NSDecimalNumber(decimal: product.price).doubleValue,
                                                     "currency": product.priceFormatStyle.currencyCode,
                                                     "seconds_to_buy": Int(Date.now.timeIntervalSince(opened))])
                withAnimation(.snappy) { welcomed = true }
            }
        }
        .tint(Brand.snow)
        .preferredColorScheme(.dark)
        .onAppear {
            opened = .now
            Analytics.capture("paywall_shown", ["from": from])
        }
        .onDisappear {
            Analytics.capture("paywall_closed", ["from": from, "purchased": purchased, "seconds_open": Int(Date.now.timeIntervalSince(opened))])
        }
    }

    private func step(_ symbol: String, _ when: String, _ what: String, last: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Image(systemName: symbol).font(.footnote.weight(.bold)).foregroundStyle(Brand.ink)
                    .frame(width: 28, height: 28).background(Brand.snow, in: Circle())
                if !last { Rectangle().fill(Brand.snow.opacity(0.35)).frame(width: 2, height: 22) }
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(when).font(.subheadline.weight(.bold)).foregroundStyle(.white)
                Text(what).font(.subheadline).foregroundStyle(Brand.muted).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 4)
        }
    }
}

// Free vs Plus, side by side: everything free first (it's a lot, and it stays free), then what Plus adds.
struct PlusCompare: View {
    private let rows: [(String, String, String)] = [ // feature, free, plus ("✓" or words)
        ("Every resort ranked by snow", "✓", "✓"),
        ("7-day forecast and snow map", "✓", "✓"),
        ("Crews and trip planning", "✓", "✓"),
        ("Widgets, Watch and Siri", "✓", "✓"),
        ("Hour by hour", "3 days", "14 days"),
        ("Ski days kept", "Last 7", "Every one"),
        ("Powder alerts", "3 resorts", "Every resort"),
        ("Your own inches per resort", "", "✓"),
        ("The 5 AM powder call", "", "✓"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Text("Free").frame(width: 76)
                Text("Plus").foregroundStyle(Brand.snow).frame(width: 84)
            }
            .font(.caption.weight(.heavy)).textCase(.uppercase).foregroundStyle(Brand.muted)
            .padding(.bottom, 8)
            ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                HStack {
                    Text(row.0).font(.subheadline).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 6)
                    cell(row.1, plus: false).frame(width: 76)
                    cell(row.2, plus: true).frame(width: 84)
                }
                .padding(.vertical, 9)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(row.0): free \(spoken(row.1)), Plus \(spoken(row.2))")
                if i < rows.count - 1 { Divider().overlay(.white.opacity(0.08)) }
            }
        }
        .padding(16)
        .glassCard(20)
    }

    @ViewBuilder private func cell(_ v: String, plus: Bool) -> some View {
        if v == "✓" {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(plus ? Brand.snow : .white.opacity(0.75))
        } else if v.isEmpty {
            Text("–").foregroundStyle(Brand.muted)
        } else {
            Text(v).font(.caption.weight(.bold)).foregroundStyle(plus ? Brand.snow : .white.opacity(0.8)).multilineTextAlignment(.center)
        }
    }

    private func spoken(_ v: String) -> String { v == "✓" ? "included" : v.isEmpty ? "not included" : v }
}

// Right after buying: celebrate briefly, say what just unlocked, a note from Justin, one next step. No upsell.
struct PlusWelcome: View {
    let from: String
    var tripPass = false
    let done: () -> Void
    var seeYear: () -> Void = {}
    @State private var plus = PlusStore.shared
    @AppStorage("snowway.emailSaved") private var emailSaved = false
    @State private var burst = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static func ordinal(_ n: Int) -> String {
        let f = NumberFormatter(); f.numberStyle = .ordinal
        return f.string(from: n as NSNumber) ?? "\(n)"
    }

    var body: some View {
        ZStack {
            SkyBackground(mood: .snowing, height: 520).ignoresSafeArea()
            if !reduceMotion { SnowBurst(trigger: burst).ignoresSafeArea().allowsHitTesting(false) }
            ScrollView {
                VStack(spacing: 22) {
                    Image(systemName: "snowflake").font(.system(size: 64, weight: .bold)).foregroundStyle(Brand.snow)
                        .symbolEffect(.bounce, value: burst)
                        .padding(.top, 48)
                    VStack(spacing: 6) {
                        Text("You're in.").font(.largeTitle.weight(.heavy)).foregroundStyle(.white)
                        Group {
                            if tripPass, let ends = plus.tripPassEnds {
                                Text("Plus is yours until \(ends.formatted(.dateTime.weekday(.wide).month(.wide).day())).")
                            } else {
                                Text("Welcome to SnowWay Plus.")
                            }
                        }
                        .font(.title3.weight(.semibold)).foregroundStyle(Brand.ice).multilineTextAlignment(.center)
                    }
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(PlusFeatures.list.prefix(3), id: \.1) { symbol, title, detail in
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.snow).font(.title3)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(title).font(.headline).foregroundStyle(.white)
                                    Text(detail).font(.subheadline).foregroundStyle(Brand.muted).fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                    }
                    .padding(18)
                    .glassCard(22)
                    // The second Trip Pass: show what a whole year costs, once, plainly.
                    if tripPass, plus.tripPassesBought >= 2, let year = plus.yearlyProduct {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("That's your \(Self.ordinal(plus.tripPassesBought)) Trip Pass")
                                .font(.headline).foregroundStyle(.white)
                            Text("A whole year of Plus is \(year.displayPrice). It covers every trip, with a free week to start.")
                                .font(.subheadline).foregroundStyle(Brand.label).fixedSize(horizontal: false, vertical: true)
                            Button {
                                Analytics.capture("plus_trippass_see_year", ["passes": plus.tripPassesBought])
                                seeYear()
                            } label: { Text("See the year").font(.headline).frame(maxWidth: .infinity) }
                                .glassButton()
                        }
                        .padding(16)
                        .glassCard(20)
                    }
                    // Plus people are the most engaged: ask once for the email, after the purchase, never before.
                    if !emailSaved {
                        EmailSignup(placement: "plus_welcome", title: "The Thursday Powder Report",
                                    detail: "The resorts getting the most snow each week, so you know where to use Plus next. Unsubscribe anytime.")
                            .padding(16).glassCard(20)
                    }
                    // A note from Justin (his words; he approves the copy).
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Thanks for backing SnowWay. Go find the deep days.").font(.body.italic()).foregroundStyle(.white)
                        Text("Justin").font(.subheadline.weight(.semibold)).foregroundStyle(Brand.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)
                    Button {
                        Analytics.capture("plus_next_step", ["from": from])
                        done()
                        AppShell.route("/notifications")
                    } label: { Label("Set up your powder alerts", systemImage: "bell.badge.fill") }
                        .buttonStyle(PrimaryButtonStyle())
                    Button("Done", action: done).font(.subheadline.weight(.semibold)).tint(.white)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 30)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
        }
        .preferredColorScheme(.dark)
        .sensoryFeedback(.success, trigger: burst)
        .onAppear {
            burst += 1
            Analytics.screen("plus_welcome", ["from": from])
        }
    }
}

// A short burst of snow: cyan and white flakes fall and fade over about 1.2 seconds.
struct SnowBurst: View {
    let trigger: Int
    @State private var start = Date.distantPast
    private let flakes: [(x: Double, size: Double, speed: Double, drift: Double, cyan: Bool)] = (0..<90).map { i in
        var g = SystemRandomNumberGenerator()
        _ = i
        return (Double.random(in: 0...1, using: &g), Double.random(in: 3...9, using: &g), Double.random(in: 0.6...1.3, using: &g),
                Double.random(in: -40...40, using: &g), Bool.random(using: &g))
    }

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSince(start)
            Canvas { gc, size in
                guard t >= 0, t < 1.6 else { return }
                for f in flakes {
                    let y = -20 + t * f.speed * size.height * 0.8
                    let x = f.x * size.width + f.drift * t
                    let alpha = max(0, 1 - t / 1.6)
                    gc.opacity = alpha
                    gc.fill(Path(ellipseIn: CGRect(x: x, y: y, width: f.size, height: f.size)),
                            with: .color(f.cyan ? Brand.snow : .white))
                }
            }
        }
        .onChange(of: trigger, initial: true) { _, _ in start = .now }
    }
}

// The day-12 reminder: 2 days before a trial ends, a plain note (no surprise charges).
enum PlusReminder {
    static func schedule(trialEnds: Date?) {
        guard let ends = trialEnds, let fire = Calendar.current.date(byAdding: .day, value: -2, to: ends), fire > .now else { return }
        let content = UNMutableNotificationContent()
        content.title = "Your Plus trial ends in 2 days"
        content.body = "Keep it, or cancel anytime in Settings before then."
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
        let request = UNNotificationRequest(identifier: "plus-trial-reminder",
                                            content: content, trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
        UNUserNotificationCenter.current().add(request)
    }
}

// MARK: - Profile

// You: photo, first name and pass (what your crews see), Plus, and the app's settings and connections.
@MainActor @Observable
final class Profile {
    static let shared = Profile()
    var name: String = UserDefaults.standard.string(forKey: "snowway.profile.name") ?? "" {
        didSet { UserDefaults.standard.set(name, forKey: "snowway.profile.name") }
    }
    private(set) var photo: UIImage? = Profile.loadPhoto()

    private static var photoURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("profile.jpg")
    }
    private static func loadPhoto() -> UIImage? { (try? Data(contentsOf: photoURL)).flatMap(UIImage.init(data:)) }

    func setPhoto(_ image: UIImage?) {
        photo = image
        if let data = image?.jpegData(compressionQuality: 0.85) { try? data.write(to: Self.photoURL, options: .completeFileProtection) }
        else { try? FileManager.default.removeItem(at: Self.photoURL) }
    }

    var initial: String { name.trimmingCharacters(in: .whitespaces).prefix(1).uppercased() }
}

// The round picture at the top right of Powder: your photo, your initial, or a plain person.
struct ProfileButton: View {
    @State private var profile = Profile.shared
    @State private var plus = PlusStore.shared
    @State private var open = false
    @State private var welcome = false // DEBUG screenshots only
    @State private var badge = AlertsBadge.shared

    var body: some View {
        Button { open = true } label: {
            Group {
                if let photo = profile.photo {
                    Image(uiImage: photo).resizable().scaledToFill()
                } else if !profile.initial.isEmpty {
                    Text(profile.initial).font(.headline.weight(.heavy)).foregroundStyle(Brand.ink)
                        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Brand.ice)
                } else {
                    Image(systemName: "person.fill").font(.body.weight(.semibold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, maxHeight: .infinity).background(.white.opacity(0.1))
                }
            }
            .frame(width: 38, height: 38)
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(plus.isActive ? Brand.snow : .white.opacity(0.14), lineWidth: plus.isActive ? 2 : 1))
            .overlay(alignment: .topTrailing) { // unseen alerts
                if badge.unseen > 0 { Circle().fill(.red).frame(width: 11, height: 11).overlay(Circle().strokeBorder(Brand.ink, lineWidth: 2)).offset(x: 2, y: -2) }
            }
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Your profile and settings")
        .sheet(isPresented: $open) { ProfileView() }
        #if DEBUG
        .task { // screenshots: SNOWWAY_SHEET=profile (or plus) opens the profile
            if ["profile", "plus"].contains(ProcessInfo.processInfo.environment["SNOWWAY_SHEET"] ?? "") { try? await Task.sleep(for: .seconds(1.5)); open = true }
            if ProcessInfo.processInfo.environment["SNOWWAY_SHEET"] == "welcome" { try? await Task.sleep(for: .seconds(1.5)); welcome = true }
        }
        .sheet(isPresented: $welcome) { PlusWelcome(from: "profile") { welcome = false } }
        #endif
    }
}

struct ProfileView: View {
    @State private var profile = Profile.shared
    @State private var plus = PlusStore.shared
    @State private var pass = PassChoice.saved
    @State private var item: PhotosPickerItem?
    @State private var showPlus = false
    @AppStorage(CrewDays.shareKey) private var shareDays = true
    @State private var pickingAirport = false
    @State private var restoring = false
    @AppStorage(HomeAirport.key) private var homeAirport = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    plusCard
                    settings
                    about
                }
                .padding()
                .padding(.bottom, 24)
                .readableColumn(560)
            }
            .scrollDismissesKeyboard(.interactively)
            .background { SkyBackground(mood: .bluebird, height: 360).ignoresSafeArea() }
            .navigationTitle("You")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .sheet(isPresented: $showPlus) { PlusSheet(from: "profile") }
            .sheet(isPresented: $pickingAirport) { AirportPicker() }
            .onChange(of: item) { _, picked in
                Task {
                    guard let data = try? await picked?.loadTransferable(type: Data.self), let image = UIImage(data: data) else { return }
                    profile.setPhoto(image.squareThumbnail(600))
                    Analytics.capture("profile_photo_set")
                }
            }
            .onAppear { Analytics.screen("profile") }
            #if DEBUG
            .task { if ProcessInfo.processInfo.environment["SNOWWAY_SHEET"] == "plus" { try? await Task.sleep(for: .seconds(1)); showPlus = true } }
            #endif
        }
        .tint(.white)
        .preferredColorScheme(.dark)
    }

    // Your photo (tap to change), your first name and your pass: what your crews see.
    private var header: some View {
        // Read here, not inside the picker's label (that closure isn't on the main actor).
        let photo = profile.photo, initial = profile.initial, active = plus.isActive
        return VStack(spacing: 14) {
            PhotosPicker(selection: $item, matching: .images) {
                ZStack(alignment: .bottomTrailing) {
                    Group {
                        if let photo {
                            Image(uiImage: photo).resizable().scaledToFill()
                        } else {
                            Group {
                                if initial.isEmpty { Image(systemName: "person.fill").font(.system(size: 46)) }
                                else { Text(initial).font(.system(size: 44, weight: .heavy, design: .rounded)) }
                            }
                            .foregroundStyle(Brand.ink).frame(maxWidth: .infinity, maxHeight: .infinity).background(Brand.ice)
                        }
                    }
                    .frame(width: 104, height: 104).clipShape(Circle())
                    .overlay(Circle().strokeBorder(active ? Brand.snow : .white.opacity(0.2), lineWidth: 3))
                    Image(systemName: "camera.fill").font(.footnote.weight(.bold)).foregroundStyle(Brand.ink)
                        .frame(width: 30, height: 30).background(.white, in: Circle())
                }
            }
            .accessibilityLabel(profile.photo == nil ? "Add a photo" : "Change your photo")
            TextField("", text: $profile.name, prompt: Text(verbatim: "Your first name").foregroundStyle(Brand.muted))
                .font(.title2.weight(.bold)).multilineTextAlignment(.center).foregroundStyle(.white)
                .textContentType(.givenName).submitLabel(.done)
            if plus.isActive {
                Label("Plus member", systemImage: "snowflake").font(.caption.weight(.heavy)).textCase(.uppercase)
                    .foregroundStyle(Brand.ink).padding(.horizontal, 10).padding(.vertical, 5).background(Brand.snow, in: Capsule())
            }
            Text("Your crews see your first name and pass. Your photo stays on this phone.").font(.footnote).foregroundStyle(Brand.muted)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private var plusCard: some View {
        if plus.isActive {
            HStack(spacing: 14) {
                Image(systemName: "snowflake").font(.title2.weight(.bold)).foregroundStyle(Brand.snow)
                VStack(alignment: .leading, spacing: 2) {
                    Text("SnowWay Plus").font(.headline).foregroundStyle(.white)
                    Text(plus.activePlan == "lifetime" ? "Founding member, for life. Thank you." : "Thanks for backing SnowWay.")
                        .font(.subheadline).foregroundStyle(Brand.muted)
                }
                Spacer()
                if plus.activePlan != "lifetime" {
                    Button("Manage") { Task { await openManage() } }.font(.subheadline.weight(.semibold))
                }
            }
            .padding(16).glassCard(20)
        } else {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: "snowflake").foregroundStyle(Brand.snow)
                    Text("SnowWay Plus").font(.headline).foregroundStyle(.white)
                }
                Text("You already get a lot, free. Plus goes deeper.").font(.subheadline).foregroundStyle(Brand.muted)
                PlusCompare()
                Button { PlusStore.gate("profile_card"); showPlus = true } label: { Text("See Plus") }
                    .buttonStyle(PrimaryButtonStyle())
            }
            .padding(16).glassCard(20)
        }
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Settings")
            VStack(spacing: 0) {
                row("ticket.fill", "Your pass") {
                    Menu {
                        Picker("Pass", selection: $pass) {
                            ForEach(PassChoice.allCases) { Text($0 == .all ? "No pass, all resorts" : $0.label).tag($0) }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(pass == .all ? "None" : pass.label).foregroundStyle(Brand.muted)
                            Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundStyle(Brand.muted)
                        }
                    }
                }
                divider
                Button { pickingAirport = true } label: {
                    row("airplane", "Home airport") {
                        Text(HomeAirport.find(homeAirport).map(\.code) ?? "Set").foregroundStyle(Brand.muted)
                    }
                }
                .buttonStyle(.plain)
                divider
                Button {
                    dismiss()
                    AppShell.route("/notifications")
                } label: {
                    row("bell.badge.fill", "Alerts and notifications") {
                        HStack(spacing: 6) {
                            if AlertsBadge.shared.unseen > 0 {
                                Text("\(AlertsBadge.shared.unseen)").font(.caption.weight(.bold)).foregroundStyle(.white)
                                    .padding(.horizontal, 7).padding(.vertical, 2).background(.red, in: Capsule())
                            }
                            Image(systemName: "chevron.right").foregroundStyle(Brand.muted)
                        }
                    }
                }
                .buttonStyle(.plain)
                divider
                // Totals only (resort, date, vertical, runs, top speed), never the route. On unless you turn it off.
                row("person.3.fill", "Share ski days with my crews") {
                    Toggle("", isOn: $shareDays).labelsHidden().tint(Brand.snow)
                }
            }
            .glassCard(18)
            Text("Crews see each day's resort, vertical, runs and top speed on their leaderboard. Never your route.")
                .font(.footnote).foregroundStyle(Brand.muted).padding(.horizontal, 4)
        }
        .onChange(of: shareDays) { _, on in Analytics.capture("crew_day_sharing", ["on": on]) }
        .onChange(of: pass) { _, choice in
            NativeAlerts.savePass(choice)
            NotificationCenter.default.post(name: .snowWayPassChanged, object: nil)
        }
    }

    private var about: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("About")
            VStack(spacing: 0) {
                Button {
                    restoring = true
                    Task { await plus.restore(); restoring = false }
                } label: {
                    row("arrow.clockwise", "Restore purchases") { if restoring { ProgressView() } }
                }
                .buttonStyle(.plain)
                divider
                Link(destination: NativeAPI.page("/privacy")) { row("hand.raised.fill", "Privacy") { Image(systemName: "arrow.up.right").foregroundStyle(Brand.muted) } }
                divider
                Link(destination: NativeAPI.page("/terms")) { row("doc.text", "Terms") { Image(systemName: "arrow.up.right").foregroundStyle(Brand.muted) } }
            }
            .glassCard(18)
            Text("SnowWay \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")")
                .font(.footnote).foregroundStyle(Brand.muted).frame(maxWidth: .infinity)
        }
    }

    private var divider: some View { Divider().overlay(.white.opacity(0.1)).padding(.leading, 52) }

    private func row<Trailing: View>(_ symbol: String, _ title: String, @ViewBuilder trailing: () -> Trailing) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol).foregroundStyle(Brand.snow).frame(width: 24)
            Text(title).foregroundStyle(.white)
            Spacer()
            trailing()
        }
        .padding(.horizontal, 14).padding(.vertical, 13)
        .contentShape(Rectangle())
    }

    private func openManage() async {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
        try? await AppStore.showManageSubscriptions(in: scene)
        await plus.refresh()
    }
}

extension UIImage {
    // A centered square, at most `side` pixels, for profile photos.
    func squareThumbnail(_ side: CGFloat) -> UIImage {
        let edge = min(size.width, size.height)
        let crop = CGRect(x: (size.width - edge) / 2, y: (size.height - edge) / 2, width: edge, height: edge)
        let target = CGSize(width: min(side, edge), height: min(side, edge))
        return UIGraphicsImageRenderer(size: target).image { _ in
            draw(in: CGRect(x: -crop.minX * target.width / edge, y: -crop.minY * target.height / edge,
                            width: size.width * target.width / edge, height: size.height * target.height / edge))
        }
    }
}
