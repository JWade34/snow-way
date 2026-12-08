import CoreLocation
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
    @State private var passTops: [PassChoice: PowderRow] = [:] // each pass's snowiest resort this week, on the pass rows
    @State private var pick: PowderRow?                         // the reveal: your best bet, on your pass, near you if allowed
    @State private var pickNear = false
    @State private var working = false
    // A friend who tapped "Get it" on an invite in Safari (crew, trip or ride tag) has the link copied. Checking for a link
    // doesn't read the clipboard (no prompt; Safari copies it as text); the Paste button reads it only when tapped.
    @State private var inviteWaiting = UIPasteboard.general.hasURLs || UIPasteboard.general.hasStrings
    @State private var pasteMiss = false
    @State private var picked: SnowDay?      // the day under your finger on the sample chart
    @State private var dragged = false
    @State private var scrubbedAt = Date.distantPast // the chart's last change: a swipe on the chart is a scrub, not a page turn
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ZStack {
            if step == 0 && sample != nil {
                // The first thing you touch: the sky follows the day under your finger.
                SkyBackground(mood: introMood, height: 900).ignoresSafeArea()
            } else {
                LinearGradient(colors: [Color(red: 18 / 255, green: 56 / 255, blue: 90 / 255), Brand.ink, .black],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                if !reduceMotion { Snowfall(density: 40).ignoresSafeArea().opacity(0.6) }
            }
            VStack(spacing: 0) {
                progress.padding(.top, 12).opacity(step == 4 ? 0 : 1)
                // Scrolls only when it doesn't fit (big text on a small phone), so the button is always reachable.
                GeometryReader { geo in
                    ScrollView {
                        Group {
                            switch step {
                            case 0: intro
                            case 1: passStep
                            case 2: locationStep
                            case 3: alertsStep
                            default: revealStep
                            }
                        }
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity)))
                        .padding(.top, 48).padding(.bottom, 20)
                        // Top-aligned, so every screen's title starts at the same height (12/8).
                        .frame(minHeight: geo.size.height, alignment: .top)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
                // One Continue in the same place on every screen, so tapping through never chases a moving button.
                // On the location and alerts screens it goes straight to Apple's prompt (5.1.1(iv): no "Not now").
                VStack(spacing: 10) {
                    primary(working ? "One second…" : step == 4 ? (pick.map { "See \($0.name.components(separatedBy: " (").first ?? $0.name)" } ?? "Let's go") : "Continue") { forward() }
                        .disabled(working)
                    ZStack(alignment: .top) {
                        if step == 0 && inviteWaiting { invitePaste }
                    }
                    .frame(height: 84, alignment: .top)
                }
            }
            .padding(.horizontal, 24)
            .readableColumn(560)
        }
        .contentShape(Rectangle())
        .simultaneousGesture(swipe) // alongside the scroll view; a drag on the chart scrubs it and never turns the page
        .preferredColorScheme(.dark)
        .sensoryFeedback(.selection, trigger: step)
        .sensoryFeedback(.selection, trigger: pass)
        .task {
            sample = try? await NativeAPI.powder(pass: nil, limit: 3).resorts.first
            for choice in PassChoice.allCases where choice != .all {
                if let top = try? await NativeAPI.powder(pass: choice.apiValue, limit: 1).resorts.first, top.week > 0 { passTops[choice] = top }
            }
            #if DEBUG
            if let i = ProcessInfo.processInfo.environment["SNOWWAY_SCRUB"].flatMap(Int.init), i < sampleDays.count { picked = sampleDays[i] }
            #endif
        }
        .onChange(of: picked) { _, day in
            scrubbedAt = .now
            if day != nil { withAnimation(.snappy) { dragged = true } }
        }
    }

    private var sampleDays: [SnowDay] {
        let today = Calendar.current.startOfDay(for: .now)
        return (sample?.dailyIn ?? []).enumerated().map { i, v in
            SnowDay(date: Calendar.current.date(byAdding: .day, value: i, to: today)!, inches: v)
        }
    }

    private var introMood: SkyMood {
        guard let picked else { return sample?.mood ?? .snowing }
        return picked.inches >= 6 ? .storm : picked.inches > 0 ? .snowing : .bluebird
    }

    // The steps, and Skip on the first two (the location and alert screens go straight to Apple's prompt, so they
    // keep one Continue button: guideline 5.1.1(iv)). Skipping asks again later, where it's needed.
    private var progress: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                ForEach(0..<4) { i in
                    Capsule().fill(i <= step ? Color.white : Color.white.opacity(0.18)).frame(height: 4)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Step \(step + 1) of 4")
            // Always takes its space (hidden on the permission screens), so the bars and titles never shift.
            Button("Skip") {
                Analytics.capture("welcome_skip", ["step": step + 1])
                done()
            }
            .font(.subheadline.weight(.semibold)).foregroundStyle(Brand.label)
            .opacity(step < 2 ? 1 : 0)
            .disabled(step >= 2)
            .accessibilityHidden(step >= 2)
        }
        .frame(height: 44)
    }

    @ViewBuilder private var intro: some View {
        // Big text sizes get the simple screen, so the button always fits.
        if let sample, !sampleDays.isEmpty, !typeSize.isAccessibilitySize { playIntro(sample) } else { plainIntro }
    }

    // Moonlitt-style: learn the app by touching it. A real resort's week, live, that you can drag across.
    private func playIntro(_ row: PowderRow) -> some View {
        VStack(spacing: 20) {
            Text("Find the powder before everyone else")
                .font(.largeTitle.weight(.heavy)).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .lastTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(row.name).font(.title3.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
                        Text(picked.map { $0.date.formatted(.dateTime.weekday(.wide)) } ?? "Most snow this week")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(picked == nil ? Brand.label : .white)
                    }
                    Spacer(minLength: 8)
                    Group {
                        if let picked { Text(picked.inches.inchesText).contentTransition(.numericText(value: picked.inches)) }
                        else { Text(row.week.inches) }
                    }
                    .font(.snowNumber(54))
                    .foregroundStyle(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                    .shadow(color: Brand.snow.opacity(0.35), radius: 14, y: 4)
                }
                SnowChart(days: sampleDays, selected: $picked, height: 96, showAxes: false)
            }
            .padding(18)
            .glassCard(26)
            .animation(.snappy(duration: 0.2), value: picked)
            .accessibilityElement(children: .contain)
            // A plain line, not a "drag" instruction: an instruction made the first screen feel like a task to finish (12/8).
            // The chart still answers a finger for anyone who tries.
            Text("Every ski resort ranked by the snow coming in the next 7 days. No account needed.")
                .font(.title3).foregroundStyle(Brand.muted).multilineTextAlignment(.center)
        }
    }

    private var plainIntro: some View {
        VStack(spacing: 22) {
            Image(systemName: "snowflake")
                .font(.system(size: 64, weight: .bold))
                .foregroundStyle(LinearGradient(colors: [Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                .symbolEffect(.pulse, options: .repeating, isActive: !reduceMotion)
            Text("Find the powder before everyone else")
                .font(.largeTitle.weight(.heavy)).multilineTextAlignment(.center)
            Text("Every resort ranked by the snow coming in the next 7 days. No account needed.")
                .font(.title3).foregroundStyle(Brand.muted).multilineTextAlignment(.center)
        }
    }

    // "Got an invite?": opens the crew, trip or ride tag from the link Safari copied (as the person who joined there).
    private var invitePaste: some View {
        VStack(spacing: 8) {
            Text("Got an invite from a friend? Paste it to open it.").font(.subheadline).foregroundStyle(Brand.muted)
            PasteButton(payloadType: String.self) { strings in
                guard let path = strings.lazy.compactMap(Self.invitePath).first else { pasteMiss = true; return }
                Task { @MainActor in
                    done()
                    AppShell.route(path)
                }
            }
            .tint(.white.opacity(0.16))
            .labelStyle(.titleAndIcon)
            if pasteMiss {
                Text("No invite link copied. Tap the link in your texts instead.").font(.footnote).foregroundStyle(Brand.amber)
            }
        }
        .padding(.top, 6)
    }

    // Any invite a friend sent: a crew (snowway.app/crew/abcd1234, or a claim link /crew/abcd1234/claim?key=… that opens
    // the crew as you), a trip (/trip/abcd1234) or a ride tag (/r/abcd1234). Safari's "Get it" buttons copy these.
    static func invitePath(_ text: String) -> String? {
        let pattern = /snowway\.app(\/crew\/[a-z0-9]{8}(?:\/claim\?key=[^\s]+)?|\/trip\/[a-z0-9]{8}|\/r\/[a-z0-9]{8})/.ignoresCase()
        guard let match = text.firstMatch(of: pattern) else { return nil }
        let path = String(match.1)
        return path.contains("/claim?") ? path : path.lowercased()
    }

    private var passStep: some View {
        VStack(spacing: 18) {
            Text("Got a ski pass?").font(.largeTitle.weight(.heavy))
            Text("We'll put the powder you can ski first. Here's where each pass is getting the most snow this week.")
                .font(.title3).foregroundStyle(Brand.muted).multilineTextAlignment(.center)
            VStack(spacing: 10) {
                ForEach(PassChoice.allCases) { choice in
                    let on = choice == pass
                    Button { withAnimation(.snappy) { pass = choice } } label: {
                        HStack {
                            Text(choice == .all ? "No pass, show me everything" : choice.label).font(.headline)
                            Spacer()
                            // Live: where each pass is getting the most snow right now.
                            if let top = passTops[choice] {
                                Text("\(top.name.components(separatedBy: " (").first ?? top.name) \(top.week)″")
                                    .font(.subheadline.weight(.semibold)).foregroundStyle(Brand.ice).lineLimit(1).minimumScaleFactor(0.7)
                            }
                            Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title3)
                        }
                        .padding(.horizontal, 18).padding(.vertical, 14)
                        .foregroundStyle(.white)
                        // Selected is a frosted white, not solid white, so it never looks like the Continue button.
                        .background(Color.white.opacity(on ? 0.22 : 0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(on ? 0.85 : 0), lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
    }

    // Location: the closest mountains on Near me, and ski days on the Track tab. One Continue, straight to Apple's prompt
    // (5.1.1(iv)); skipped when it was already answered.
    private var locationStep: some View {
        VStack(spacing: 18) {
            Text("Snow near you. Every run tracked.").font(.largeTitle.weight(.heavy)).multilineTextAlignment(.center)
            Text("Your location finds the closest mountains, and records your runs when you start a ski day.")
                .font(.title3).foregroundStyle(Brand.muted).multilineTextAlignment(.center)
            locationPayoff
        }
        .onAppear { if !TrackRecorder.shared.locationUndecided { next() } } // already answered: nothing to ask
    }

    // The picture of what saying yes gets you (Epic's onboarding does this well): the closest mountain with its snow,
    // and an example ski day with its runs as bars. Marked as an example so nobody reads it as their own data.
    private var locationPayoff: some View {
        let runs: [Double] = [0.55, 0.8, 0.45, 1, 0.7, 0.9, 0.6, 0.85, 0.5, 0.75, 0.95]
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "location.fill").font(.subheadline).foregroundStyle(Brand.ink)
                    .frame(width: 32, height: 32).background(Brand.snow, in: Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text(sample?.name ?? "Your closest mountain").font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                    Text("Example · snow this week").font(.caption).foregroundStyle(Brand.muted)
                }
                Spacer(minLength: 6)
                if let sample { Text(sample.week.inches).font(.snowNumber(28)).foregroundStyle(Brand.ice) }
            }
            Divider().overlay(Color.white.opacity(0.15))
            HStack(alignment: .firstTextBaseline) {
                Text("Example ski day").font(.caption.weight(.bold)).foregroundStyle(Brand.label).textCase(.uppercase)
                Spacer()
                Text("11 runs · 14,108 ft").font(.caption.weight(.semibold)).foregroundStyle(.white)
            }
            HStack(alignment: .bottom, spacing: 5) {
                ForEach(runs.indices, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(LinearGradient(colors: [Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                        .frame(height: 54 * runs[i])
                }
            }
            .frame(height: 54, alignment: .bottom)
        }
        .padding(16)
        .glassCard(22)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Example: \(sample?.name ?? "a mountain near you") and its snow this week, and a ski day of 11 runs and 14,108 feet, recorded with your phone in your pocket.")
    }

    private var alertsStep: some View {
        VStack(spacing: 18) {
            Text("Hear about big storms first").font(.largeTitle.weight(.heavy)).multilineTextAlignment(.center)
            Text("One notification when a big storm lines up\(pass == .all ? "" : " on \(pass.label)"). No spam.")
                .font(.title3).foregroundStyle(Brand.muted).multilineTextAlignment(.center)
            // A sample notification built from this week's real forecast.
            HStack(alignment: .top, spacing: 12) {
                Image("IconCyan").resizable().frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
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
        }
    }

    // The payoff: your best bet this week from what you just told us (pass, and location if you shared it), then the two
    // other things SnowWay does that people don't expect: the ski day tracker and trip planning with friends.
    private var revealStep: some View {
        VStack(spacing: 18) {
            Text("Your powder this week").font(.largeTitle.weight(.heavy)).multilineTextAlignment(.center)
            if let pick {
                VStack(alignment: .leading, spacing: 10) {
                    Text((pickNear ? "Best bet near you" : "Best bet") + (pass == .all ? "" : " on \(pass.label)"))
                        .font(.caption.weight(.heavy)).tracking(1.1).textCase(.uppercase).foregroundStyle(Brand.label)
                    HStack(alignment: .lastTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pick.name).font(.title2.weight(.bold)).lineLimit(2).minimumScaleFactor(0.7)
                            Text([pick.region, pick.miles.map { "\($0) mi away" }].compactMap { $0 }.joined(separator: " · "))
                                .font(.subheadline).foregroundStyle(Brand.muted).lineLimit(1)
                        }
                        Spacer(minLength: 8)
                        Text(pick.week.inches).font(.snowNumber(54))
                            .foregroundStyle(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                            .shadow(color: Brand.snow.opacity(0.35), radius: 14, y: 4)
                    }
                    if let d = pick.dailyIn, !d.isEmpty {
                        SnowChart(days: d.enumerated().map { i, v in SnowDay(date: Calendar.current.date(byAdding: .day, value: i, to: Calendar.current.startOfDay(for: .now))!, inches: v) },
                                  selected: .constant(nil), height: 64, showAxes: false)
                    }
                }
                .padding(18)
                .glassCard(26)
                .accessibilityElement(children: .combine)
            } else {
                LoadingBlock(height: 170, radius: 26)
            }
            VStack(spacing: 10) {
                revealTile("figure.skiing.downhill", "Track your ski day", "Tap Start, phone in your pocket: runs, vertical and top speed on the trail map.")
                revealTile("person.3.fill", "Plan a trip with friends", "Pick dates, see the snow, one link for the group chat.")
            }
        }
        .task { if pick == nil { await loadPick() } }
    }

    private func revealTile(_ symbol: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol).font(.title3).foregroundStyle(Brand.snow).frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(Brand.muted).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // Near you (within a long drive) when location is on, else the snowiest on your pass anywhere.
    private func loadPick() async {
        if TrackRecorder.shared.locationAllowed, let here = try? await OneShotLocation().get(),
           let near = try? await NativeAPI.powder(pass: pass.apiValue, near: (here.coordinate.latitude, here.coordinate.longitude), limit: 1).resorts.first, near.week > 0 {
            pick = near; pickNear = true
        } else {
            pick = try? await NativeAPI.powder(pass: pass.apiValue, limit: 1).resorts.first
            pickNear = false
        }
    }

    private func openPick() {
        Analytics.capture("welcome_reveal", ["resort": pick?.slug ?? "", "near": pickNear])
        done()
        if let slug = pick?.slug { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { AppShell.route("/resorts/\(slug)") } }
    }

    private func primary(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(PrimaryButtonStyle())
            .padding(.top, 8)
    }

    // Continue on the location screen: Apple's prompt, then on.
    private func allowLocation() {
        working = true
        Task {
            let recorder = TrackRecorder.shared
            if recorder.locationUndecided {
                recorder.askLocation()
                for _ in 0..<240 where recorder.locationUndecided { try? await Task.sleep(for: .milliseconds(250)) }
            }
            Analytics.capture("welcome_location", ["result": recorder.locationAllowed ? "on" : "declined"])
            working = false
            next()
        }
    }

    // Continue on the alerts screen: Apple's prompt, then into the app.
    private func allowAlerts() {
        working = true
        Task {
            let on = await NativeAlerts.enable(resortId: nil)
            Analytics.capture("welcome_alerts", ["result": on ? "on" : "declined"])
            working = false
            next()
        }
    }

    // The bars at the top look like stories, so a swipe works like them (tester, 12/8): left is the same as Continue
    // on every screen (on the permission screens that means Apple's prompt, never a way around it); right goes back.
    private func forward() {
        guard !working else { return }
        switch step {
        case 0: next()
        case 1: pass.save(); next()
        case 2: allowLocation()
        case 3: allowAlerts()
        default: openPick()
        }
    }

    private func back() {
        guard step > 0, step < 4, !working else { return } // the reveal comes after Apple's prompts: no going back
        withAnimation(.snappy) {
            step -= 1
            if step == 2 && !TrackRecorder.shared.locationUndecided { step = 1 } // answered already: it would skip ahead again
        }
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 30).onEnded { g in
            let dx = g.translation.width, dy = g.translation.height
            guard abs(dx) > abs(dy) * 1.5, abs(dx) > 60, Date().timeIntervalSince(scrubbedAt) > 0.6 else { return }
            Analytics.capture("welcome_swipe", ["step": step + 1, "forward": dx < 0])
            dx < 0 ? forward() : back()
        }
    }

    private func next() {
        Analytics.capture("welcome_step", ["step": step + 1, "dragged": dragged])
        withAnimation(.snappy) { step += 1 }
    }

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

