import SwiftUI

// First launch: what SnowWay does, your pass, then a soft ask before iOS's own notification prompt
// (iOS only lets an app ask once, and people who see why first say yes far more often). Each step can be skipped.
struct WelcomeView: View {
    static let seenKey = "snowway.nativeWelcomeSeen"
    let finish: () -> Void

    @State private var step: Int = {
        #if DEBUG
        if let s = ProcessInfo.processInfo.environment["SNOWWAY_WELCOME_STEP"], let n = Int(s) { return n } // screenshots
        #endif
        return 0
    }()
    @State private var pass: PassChoice = .saved
    @State private var sample: PowderRow?
    @State private var working = false
    // A friend who tapped "Get it" on a crew invite in Safari has their crew link copied. Checking for a link
    // doesn't read the clipboard (no prompt; Safari copies it as text); the Paste button reads it only when tapped.
    @State private var inviteWaiting = UIPasteboard.general.hasURLs || UIPasteboard.general.hasStrings
    @State private var pasteMiss = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 18 / 255, green: 56 / 255, blue: 90 / 255), Brand.ink, .black],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            if !reduceMotion { Snowfall(density: 40).ignoresSafeArea().opacity(0.6) }
            VStack(spacing: 0) {
                progress.padding(.top, 12)
                Spacer(minLength: 20)
                Group {
                    switch step {
                    case 0: intro
                    case 1: passStep
                    default: alertsStep
                    }
                }
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity)))
                Spacer(minLength: 20)
            }
            .padding(.horizontal, 24)
        }
        .preferredColorScheme(.dark)
        .sensoryFeedback(.selection, trigger: step)
        .sensoryFeedback(.selection, trigger: pass)
        .task { sample = try? await NativeAPI.powder(pass: nil, limit: 3).resorts.first }
    }

    private var progress: some View {
        HStack(spacing: 6) {
            ForEach(0..<3) { i in
                Capsule().fill(i <= step ? Brand.snow : Brand.line).frame(height: 4)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(step + 1) of 3")
    }

    private var intro: some View {
        VStack(spacing: 22) {
            Image(systemName: "snowflake")
                .font(.system(size: 64, weight: .bold))
                .foregroundStyle(LinearGradient(colors: [Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                .symbolEffect(.pulse, options: .repeating, isActive: !reduceMotion)
            Text("Find the powder before everyone else")
                .font(.largeTitle.weight(.heavy)).multilineTextAlignment(.center)
            Text("Every resort ranked by the snow coming in the next 7 days, updated every 6 hours. Free, no account.")
                .font(.title3).foregroundStyle(Brand.muted).multilineTextAlignment(.center)
            primary("Let's find powder") { next() }
            if inviteWaiting { invitePaste }
        }
    }

    // "Got a crew invite?": opens the crew from the link Safari copied, as the same person who joined there.
    private var invitePaste: some View {
        VStack(spacing: 8) {
            Text("Got a crew invite? Paste it to open your crew.").font(.subheadline).foregroundStyle(Brand.muted)
            PasteButton(payloadType: String.self) { strings in
                guard let path = strings.lazy.compactMap(Self.crewPath).first else { pasteMiss = true; return }
                Task { @MainActor in
                    done()
                    AppShell.route(path)
                }
            }
            .tint(Brand.card)
            .labelStyle(.titleAndIcon)
            if pasteMiss {
                Text("No crew link copied. Tap the link in your texts instead.").font(.footnote).foregroundStyle(Brand.amber)
            }
        }
        .padding(.top, 6)
    }

    // snowway.app/crew/abcd1234, or a claim link (/crew/abcd1234/claim?key=…) that opens the crew as you.
    static func crewPath(_ text: String) -> String? {
        guard let match = text.firstMatch(of: /snowway\.app(\/crew\/[a-z0-9]{8}(?:\/claim\?key=[^\s]+)?)/.ignoresCase()) else { return nil }
        return String(match.1)
    }

    private var passStep: some View {
        VStack(spacing: 18) {
            Text("Got a ski pass?").font(.largeTitle.weight(.heavy))
            Text("We'll put the powder you can ski first.").font(.title3).foregroundStyle(Brand.muted)
            VStack(spacing: 10) {
                ForEach(PassChoice.allCases) { choice in
                    let on = choice == pass
                    Button { withAnimation(.snappy) { pass = choice } } label: {
                        HStack {
                            Text(choice == .all ? "No pass, show me everything" : choice.label).font(.headline)
                            Spacer()
                            Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title3)
                        }
                        .padding(.horizontal, 18).padding(.vertical, 14)
                        .foregroundStyle(on ? Brand.ink : .white)
                        .background(on ? Brand.snow : Brand.card.opacity(0.8), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            primary("Continue") { pass.save(); next() }
        }
    }

    private var alertsStep: some View {
        VStack(spacing: 18) {
            Text("Hear about big storms first").font(.largeTitle.weight(.heavy)).multilineTextAlignment(.center)
            Text("One notification when a big storm lines up\(pass == .all ? "" : " on \(pass.label)"). No spam.")
                .font(.title3).foregroundStyle(Brand.muted).multilineTextAlignment(.center)
            // A sample notification built from this week's real forecast.
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "snowflake").font(.title2).foregroundStyle(Brand.ink)
                    .frame(width: 44, height: 44).background(Brand.snow, in: RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 2) {
                    Text("SnowWay").font(.caption.weight(.semibold)).foregroundStyle(Brand.muted)
                    Text(sample.map { "\($0.name): \($0.week)″ this week" } ?? "Big storm coming to a resort near you")
                        .font(.headline)
                    Text("Tap for the forecast and places to stay.").font(.subheadline).foregroundStyle(Brand.muted)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Example notification. \(sample.map { "\($0.name): \($0.week) inches this week" } ?? "Big storm coming to a resort near you")")
            primary(working ? "One second…" : "Turn on powder alerts") {
                working = true
                Task {
                    _ = await NativeAlerts.enable(resortId: nil)
                    working = false
                    done()
                }
            }
            .disabled(working)
            Button("Not now") { done() }.foregroundStyle(Brand.muted).padding(.top, 2)
        }
    }

    private func primary(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
        }
        .buttonStyle(.borderedProminent)
        .tint(Brand.snow)
        .foregroundStyle(Brand.ink)
        .clipShape(Capsule())
        .padding(.top, 8)
    }

    private func next() { withAnimation(.snappy) { step += 1 } }

    private func done() {
        UserDefaults.standard.set(true, forKey: Self.seenKey)
        finish()
    }
}

// Gentle falling snow. Off when Reduce Motion is on.
struct Snowfall: View {
    var density = 30
    private struct Flake { let x: Double; let speed: Double; let size: Double; let drift: Double; let phase: Double }
    @State private var flakes: [Flake] = []

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                for f in flakes {
                    let y = (t * f.speed + f.phase).truncatingRemainder(dividingBy: size.height + 20) - 10
                    let x = f.x * size.width + sin(t * 0.6 + f.phase) * f.drift
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: f.size, height: f.size)), with: .color(.white.opacity(0.7)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            flakes = (0..<density).map { _ in
                Flake(x: .random(in: 0...1), speed: .random(in: 18...45), size: .random(in: 2...5), drift: .random(in: 4...16), phase: .random(in: 0...900))
            }
        }
    }
}
