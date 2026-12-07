import Accessibility
import Charts
import CoreHaptics
import SwiftUI

// SnowWay's look in native form: deep slate, cyan snow, amber accents. Numbers use SF Rounded.
enum Brand {
    static let ink = Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255)        // slate-900
    static let card = Color(red: 30 / 255, green: 41 / 255, blue: 59 / 255)       // slate-800
    static let line = Color(red: 51 / 255, green: 65 / 255, blue: 85 / 255)       // slate-700
    static let snow = Color(red: 34 / 255, green: 211 / 255, blue: 238 / 255)      // cyan-400
    static let ice = Color(red: 165 / 255, green: 243 / 255, blue: 252 / 255)      // cyan-200
    static let amber = Color(red: 251 / 255, green: 191 / 255, blue: 36 / 255)     // amber-400
    static let muted = Color(red: 148 / 255, green: 163 / 255, blue: 184 / 255)    // slate-400
}

extension Font {
    // Big rounded numbers. They grow with the person's text size like everything else, up to half again as big
    // (past that the big hero numbers would push everything off the screen).
    static func snowNumber(_ size: CGFloat, weight: Font.Weight = .heavy) -> Font {
        let traits = UITraitCollection(preferredContentSizeCategory: UIApplication.shared.preferredContentSizeCategory)
        let scaled = min(UIFontMetrics(forTextStyle: .body).scaledValue(for: size, compatibleWith: traits), size * 1.5)
        return .system(size: scaled, weight: weight, design: .rounded).monospacedDigit()
    }
}

// Seven little bars, one per day: how the week's snow is spread out. Zero days show as a dot.
struct SnowBars: View {
    let values: [Double]
    var maxValue: Double? = nil
    var height: CGFloat = 28
    var barWidth: CGFloat = 5
    var highlightFirst = false

    var body: some View {
        let top = Swift.max(maxValue ?? values.max() ?? 0, 1)
        HStack(alignment: .bottom, spacing: barWidth * 0.7) {
            ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                Capsule()
                    .fill(value > 0 ? AnyShapeStyle(LinearGradient(colors: [Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                                    : AnyShapeStyle(Brand.line))
                    .frame(width: barWidth, height: value > 0 ? Swift.max(barWidth, height * value / top) : barWidth)
                    .opacity(highlightFirst && index > 0 ? 0.85 : 1)
            }
        }
        .frame(height: height, alignment: .bottom)
        .accessibilityHidden(true)
    }
}

// Your pass as one pill with a menu: "All resorts" or "Ikon". Replaces a row of chips that ran off the screen.
struct PassMenu: View {
    let selected: PassChoice
    var compact = false // tight title rows (big text): no ticket icon, "All" for all resorts
    let choose: (PassChoice) -> Void

    var body: some View {
        Menu {
            Picker("Pass", selection: Binding(get: { selected }, set: { if $0 != selected { choose($0) } })) {
                ForEach(PassChoice.allCases) { choice in
                    Text(choice == .all ? "All resorts" : "\(choice.label) pass").tag(choice)
                }
            }
        } label: {
            HStack(spacing: 6) {
                if !compact { Image(systemName: "ticket.fill").foregroundStyle(Brand.snow) }
                Text(selected == .all ? (compact ? "All" : "All resorts") : selected == .mountainCollective ? (compact ? "MC" : "Mtn Collective") : selected.label)
                    .foregroundStyle(.white).lineLimit(1).fixedSize() // short labels, never cut off
                Image(systemName: "chevron.down").font(.caption2.weight(.bold)).foregroundStyle(Brand.label)
            }
            .headerPill()
        }
        .accessibilityLabel("Pass: \(selected == .all ? "all resorts" : selected.label)")
        .accessibilityHint("Show only resorts on your pass")
    }
}

struct PassChips: View {
    let selected: PassChoice
    let choose: (PassChoice) -> Void

    // Wraps to a second line instead of running off the screen.
    var body: some View {
        FlowLayout(spacing: 8, lineSpacing: 8) {
                ForEach(PassChoice.allCases) { choice in
                    let on = choice == selected
                    Button { choose(choice) } label: {
                        Text(choice.label)
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .foregroundStyle(on ? Brand.ink : .white)
                            .background(on ? Color.white : Color.white.opacity(0.08), in: Capsule())
                            .overlay(Capsule().strokeBorder(on ? .clear : .white.opacity(0.12)))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                    .accessibilityLabel(choice == .all ? "All resorts" : "\(choice.label) pass")
                }
                .animation(.snappy, value: selected)
        }
        .padding(.horizontal)
    }
}

// "Updated 2 hours ago · Open-Meteo forecasts"
struct UpdatedLine: View {
    let date: Date?
    var body: some View {
        Group {
            if let date {
                Text("Updated \(date, format: .relative(presentation: .named)) · Forecasts from Open-Meteo")
            } else {
                Text("Forecasts from Open-Meteo")
            }
        }
        .font(.footnote)
        .foregroundStyle(Brand.muted)
        .multilineTextAlignment(.center)
    }
}

enum Sky {
    // An SF Symbol for the day's sky, from the forecast's description ("Heavy snow", "Partly cloudy").
    static func symbol(_ sky: String?, snow: Double) -> String {
        let s = (sky ?? "").lowercased()
        if s.contains("thunder") { return "cloud.bolt.rain.fill" }
        if s.contains("snow") || snow >= 0.5 { return snow >= 6 ? "cloud.snow.fill" : "cloud.snow" }
        if s.contains("rain") || s.contains("drizzle") || s.contains("shower") { return "cloud.rain.fill" }
        if s.contains("fog") { return "cloud.fog.fill" }
        if s.contains("clear") || s.contains("sunny") { return "sun.max.fill" }
        if s.contains("partly") || s.contains("mainly") { return "cloud.sun.fill" }
        return "cloud.fill"
    }
}

// MARK: - Round 3: color rules, glass, weather-matched skies, and the chart you can touch

// Color rules: cyan means snow and nothing else (numbers, bars, the snowflake). Actions are white. Everything else
// stays quiet in white and slate. Amber is only for warnings.
extension Brand {
    static let action = Color.white
    static let label = Color.white.opacity(0.62) // small uppercase labels
}

extension View {
    // A card: real Liquid Glass on iOS 26, a quiet slate card before that.
    @ViewBuilder func glassCard(_ radius: CGFloat = 22) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
        } else {
            self.background(Brand.card.opacity(0.55), in: RoundedRectangle(cornerRadius: radius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(.white.opacity(0.08)))
        }
    }

    // A secondary button: glass on iOS 26, bordered before that.
    @ViewBuilder func glassButton() -> some View {
        if #available(iOS 26.0, *) {
            self.buttonStyle(.glass).tint(.white)
        } else {
            self.buttonStyle(.bordered).tint(.white)
        }
    }
}

// The one main action on a screen: a white capsule.
struct PrimaryButtonStyle: ButtonStyle {
    var filled = true
    var compact = false // a short button sized to its words (Try again, Open Settings), not full width
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: compact ? nil : .infinity)
            .padding(.horizontal, compact ? 28 : 0)
            .padding(.vertical, compact ? 13 : 15)
            .foregroundStyle(filled ? Brand.ink : .white)
            .background(filled ? AnyShapeStyle(Color.white) : AnyShapeStyle(Color.white.opacity(0.12)), in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

// What the sky looks like for a forecast: a heavy gray storm, falling snow, a bluebird day, or plain clouds.
enum SkyMood: Equatable {
    case storm, snowing, bluebird, cloudy

    // From a resort's forecast: the next 3 days decide it, today's sky breaks a tie.
    static func of(week: Int, three: Int, todaySnow: Double, todaySky: String?) -> SkyMood {
        if three >= 8 || week >= 18 { return .storm }
        if three >= 1 || todaySnow >= 0.5 { return .snowing }
        let sky = (todaySky ?? "").lowercased()
        if sky.contains("clear") || sky.contains("sunny") || sky.contains("mainly") { return .bluebird }
        return week > 0 ? .snowing : (sky.isEmpty ? .bluebird : .cloudy)
    }

    var top: Color {
        switch self {
        case .storm: Color(red: 74 / 255, green: 88 / 255, blue: 110 / 255)    // heavy, low gray
        case .snowing: Color(red: 34 / 255, green: 66 / 255, blue: 100 / 255)  // soft slate blue
        case .bluebird: Color(red: 22 / 255, green: 96 / 255, blue: 176 / 255) // deep clear blue
        case .cloudy: Color(red: 58 / 255, green: 66 / 255, blue: 80 / 255)
        }
    }

    var flakes: Int {
        switch self {
        case .storm: 70
        case .snowing: 26
        case .bluebird, .cloudy: 0
        }
    }

    var name: String {
        switch self {
        case .storm: "Storm"
        case .snowing: "Snow"
        case .bluebird: "Bluebird"
        case .cloudy: "Clouds"
        }
    }
}

// The sky behind a resort: color from the forecast, falling snow on snowy days, a slow sun glow on bluebird days.
// Fades into the app's slate below the fold. Still when Reduce Motion is on.
struct SkyBackground: View {
    let mood: SkyMood
    var height: CGFloat = 560
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .top) {
            Brand.ink
            LinearGradient(colors: [mood.top, mood.top.opacity(0.55), Brand.ink], startPoint: .top, endPoint: .bottom)
                .frame(maxHeight: height)
            if mood == .bluebird {
                SunGlow(animate: !reduceMotion).frame(maxHeight: height)
            }
            if mood == .storm {
                // Heavy, low clouds.
                LinearGradient(colors: [.black.opacity(0.3), .clear], startPoint: .top, endPoint: .center).frame(maxHeight: height)
            }
            if mood.flakes > 0 && !reduceMotion {
                Snowfall(density: mood.flakes)
                    .frame(maxHeight: height)
                    .mask(LinearGradient(colors: [.white, .white, .clear], startPoint: .top, endPoint: .bottom))
                    .opacity(mood == .storm ? 0.85 : 0.6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(.easeInOut(duration: 0.8), value: mood)
        .accessibilityHidden(true)
    }
}

private struct SunGlow: View {
    let animate: Bool
    @State private var pulse = false
    var body: some View {
        GeometryReader { geo in
            RadialGradient(colors: [Color(red: 1, green: 0.96, blue: 0.85).opacity(0.38), .clear],
                           center: UnitPoint(x: 0.85, y: 0.02), startRadius: 4, endRadius: geo.size.width * (pulse ? 0.95 : 0.8))
        }
        .onAppear {
            guard animate else { return }
            withAnimation(.easeInOut(duration: 5).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}

// One day in a chart you can touch.
struct SnowDay: Identifiable, Hashable {
    let date: Date
    let inches: Double
    var id: Date { date }
}

// Snow by day as bars you can drag a finger across (the Robinhood move): the selected day lights up, the rest dim,
// and a light tick plays on each new day. The parent shows the selected day's number in its big headline.
struct SnowChart: View {
    let days: [SnowDay]
    @Binding var selected: SnowDay?
    var height: CGFloat = 200
    var brightDays = 7      // days past this are further out, so they're drawn dimmer
    var showAxes = true

    @State private var rawSelection: Date?

    var body: some View {
        let top = Swift.max(days.map(\.inches).max() ?? 0, 1)
        Chart(Array(days.enumerated()), id: \.element.id) { index, day in
            BarMark(x: .value("Day", day.date, unit: .day), y: .value("Inches", Swift.max(day.inches, top * 0.012)))
                .foregroundStyle(day.inches > 0 ? AnyShapeStyle(LinearGradient(colors: [Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                                                : AnyShapeStyle(Brand.line))
                .cornerRadius(showAxes ? 5 : 3)
                .opacity(opacity(index, day))
                .accessibilityLabel(day.date.formatted(.dateTime.weekday(.wide).month().day()))
                .accessibilityValue(day.inches.inchesText)
            if let selected, Calendar.current.isDate(selected.date, inSameDayAs: day.date) {
                RuleMark(x: .value("Day", day.date, unit: .day))
                    .foregroundStyle(.white.opacity(0.35))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }
        }
        .chartXSelection(value: $rawSelection)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge) // axis labels stay readable, not overlapping (the numbers are in the list too)
        .chartYScale(domain: 0...top * 1.08)
        .chartXAxis {
            if showAxes {
                AxisMarks(values: .stride(by: .day, count: days.count > 8 ? 2 : 1)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated)).foregroundStyle(Brand.muted)
                }
            } else {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.narrow)).foregroundStyle(Brand.muted)
                }
            }
        }
        .chartYAxis {
            if showAxes {
                // Whole inches, about 3 lines, never the same label twice (a light week used to read 1", 1", 0", 0").
                AxisMarks(position: .trailing, values: .stride(by: Swift.max(1, (Swift.max(days.map(\.inches).max() ?? 0, 1) / 3).rounded(.up)))) { value in
                    AxisGridLine().foregroundStyle(.white.opacity(0.08))
                    AxisValueLabel { if let v = value.as(Double.self) { Text("\(Int(v))″").foregroundStyle(Brand.muted) } }
                }
            } else {
                AxisMarks { _ in }
            }
        }
        .frame(height: height)
        .onChange(of: rawSelection) { _, date in
            let day = date.flatMap { d in days.first { Calendar.current.isDate($0.date, inSameDayAs: d) } }
            if day != selected { withAnimation(.snappy(duration: 0.15)) { selected = day } }
        }
        .sensoryFeedback(.selection, trigger: selected)
        .accessibilityHint("Drag across the chart to see each day")
        .accessibilityChartDescriptor(SnowChartDescriptor(days: days))
    }

    private func opacity(_ index: Int, _ day: SnowDay) -> Double {
        if let selected { return Calendar.current.isDate(selected.date, inSameDayAs: day.date) ? 1 : 0.28 }
        return index < brightDays ? 1 : 0.42
    }
}

enum ZoomTransition { static let enabled = false }

// MARK: - Round 4: the zoom into a resort, audio graphs, loading placeholders, the storm rumble

extension View {
    // A card or row that a resort's forecast zooms out of (iOS 18 and later; a normal push before that).
    // Off for now (12/5): on iOS 26 phones the zoom broke swipe-back (Apple forum reports match), and swiping back
    // matters more. Turn back on once Apple fixes it.
    @ViewBuilder func zoomSource(_ id: String, in ns: Namespace.ID, radius: CGFloat = 0) -> some View {
        if ZoomTransition.enabled, #available(iOS 18.0, *) {
            self.matchedTransitionSource(id: id, in: ns) { $0.clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous)) }
        } else {
            self
        }
    }

    @ViewBuilder func zoomDestination(_ id: String, in ns: Namespace.ID) -> some View {
        if ZoomTransition.enabled, #available(iOS 18.0, *) {
            self.navigationTransition(.zoom(sourceID: id, in: ns))
        } else {
            self
        }
    }

    // A soft light that sweeps across loading placeholders. Still when Reduce Motion is on.
    func shimmer() -> some View { modifier(Shimmer()) }
}

private struct Shimmer: ViewModifier {
    @State private var phase: CGFloat = -1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func body(content: Content) -> some View {
        content
            .overlay {
                if !reduceMotion {
                    GeometryReader { geo in
                        LinearGradient(colors: [.clear, .white.opacity(0.12), .clear], startPoint: .leading, endPoint: .trailing)
                            .frame(width: geo.size.width * 0.6)
                            .offset(x: phase * geo.size.width * 1.3)
                    }
                    .mask(content)
                    .allowsHitTesting(false)
                }
            }
            .onAppear {
                guard !reduceMotion else { return }
                phase = -1 // restart cleanly if the placeholder comes back (a tab switch while loading)
                withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) { phase = 1 }
            }
    }
}

// Shapes where the content will be, while it loads (instead of a spinner).
struct LoadingBlock: View {
    var height: CGFloat
    var radius: CGFloat = 22
    var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(.white.opacity(0.06))
            .frame(height: height)
            .shimmer()
    }
}

struct LoadingRows: View {
    var count = 6
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<count, id: \.self) { i in
                HStack(spacing: 12) {
                    Circle().fill(.white.opacity(0.08)).frame(width: 22, height: 22).padding(.leading, 3)
                    VStack(alignment: .leading, spacing: 6) {
                        Capsule().fill(.white.opacity(0.1)).frame(width: [150, 120, 170, 135, 160, 110][i % 6], height: 12)
                        Capsule().fill(.white.opacity(0.06)).frame(width: 90, height: 9)
                    }
                    Spacer()
                    Capsule().fill(.white.opacity(0.08)).frame(width: 44, height: 18)
                }
                .padding(.horizontal, 16).padding(.vertical, 16)
            }
        }
        .shimmer()
        .glassCard(22)
        .accessibilityElement()
        .accessibilityLabel("Loading")
    }
}

// The snow chart as an audio graph: VoiceOver can play it as rising and falling tones, and read each day.
struct SnowChartDescriptor: AXChartDescriptorRepresentable {
    let days: [SnowDay]

    func makeChartDescriptor() -> AXChartDescriptor {
        let names = days.map { $0.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()) }
        let top = Swift.max(days.map(\.inches).max() ?? 0, 1)
        let x = AXCategoricalDataAxisDescriptor(title: "Day", categoryOrder: names)
        let y = AXNumericDataAxisDescriptor(title: "Snow", range: 0...top, gridlinePositions: []) { value in
            "\(value.formatted(.number.precision(.fractionLength(0...1)))) inches"
        }
        let series = AXDataSeriesDescriptor(name: "Snow", isContinuous: false,
                                            dataPoints: zip(names, days).map { AXDataPoint(x: $0, y: $1.inches) })
        let total = Int(days.prefix(7).map(\.inches).reduce(0, +).rounded())
        let big = days.prefix(7).max { $0.inches < $1.inches }
        let summary = big.map { b in b.inches >= 1
            ? "\(total) inches in the next 7 days. The biggest day is \(b.date.formatted(.dateTime.weekday(.wide).month(.wide).day())) with \(b.inches.inchesText)."
            : "Little or no snow in the forecast." } ?? ""
        return AXChartDescriptor(title: "Snow forecast, \(days.count) days", summary: summary,
                                 xAxis: x, yAxis: y, additionalAxes: [], series: [series])
    }
}

// A slow rumble and a thud when you open a resort with a big storm coming (18 inches or more): you feel it before
// you read it. Bigger storms rumble harder.
@MainActor
enum StormRumble {
    private static var engine: CHHapticEngine?

    // One engine, haptics only (no audio), made the first time it's needed and restarted if the system resets it.
    private static func ready() throws -> CHHapticEngine {
        if let engine { return engine }
        let made = try CHHapticEngine()
        made.playsHapticsOnly = true
        made.isAutoShutdownEnabled = true
        made.resetHandler = { try? made.start() }
        engine = made
        return made
    }

    static func play(inches: Int) {
        guard inches >= 18, CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let engine = try ready()
            try engine.start()
            let strength = Float(min(1, 0.6 + Double(inches - 18) / 50))
            let rumble = CHHapticEvent(eventType: .hapticContinuous, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: strength),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.12),
            ], relativeTime: 0, duration: 0.85)
            let swell = CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: [
                CHHapticParameterCurve.ControlPoint(relativeTime: 0, value: 0.15),
                CHHapticParameterCurve.ControlPoint(relativeTime: 0.45, value: 1),
                CHHapticParameterCurve.ControlPoint(relativeTime: 0.85, value: 0.1),
            ], relativeTime: 0)
            let thud = CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: strength),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.35),
            ], relativeTime: 0.9)
            let player = try engine.makePlayer(with: CHHapticPattern(events: [rumble, thud], parameterCurves: [swell]))
            try player.start(atTime: CHHapticTimeImmediate + 0.35) // just after the zoom settles
        } catch {
            // No haptics on this device: nothing to do.
        }
    }
}

// iPad: keep reading lines comfortable on a wide screen, centered.
extension View {
    func readableColumn(_ width: CGFloat = 760) -> some View {
        frame(maxWidth: width).frame(maxWidth: .infinity)
    }
}

// What a screen shows when it couldn't load and has nothing saved: the page's shape, a calm line, and it loads on its
// own when the connection comes back (or every 15 seconds). Never a broken-looking screen.
struct WaitingForConnection: View {
    var what = "the forecast"
    var rows = 4
    let retry: () async -> Void
    @State private var trying = false

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "antenna.radiowaves.left.and.right").symbolEffect(.pulse, options: .repeating)
                Text("Waiting for a connection. \(what.prefix(1).uppercased() + what.dropFirst()) will load on its own when you're back online.")
                    .multilineTextAlignment(.leading)
            }
            .font(.subheadline)
            .foregroundStyle(Brand.label)
            .frame(maxWidth: .infinity, alignment: .leading)
            LoadingRows(count: rows)
            Button {
                Task { trying = true; await retry(); trying = false }
            } label: {
                if trying { ProgressView().tint(.white) } else { Text("Try now").font(.subheadline.weight(.semibold)) }
            }
            .foregroundStyle(.white)
            .disabled(trying)
        }
        .padding(.horizontal)
        .onReceive(NotificationCenter.default.publisher(for: .snowWayReconnect)) { _ in Task { await retry() } }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(15))
                if Task.isCancelled { break }
                await retry()
            }
        }
        .accessibilityElement(children: .contain)
    }
}

// "Offline. Showing the forecast from 2 hours ago." above a screen that's showing its saved copy.
struct OfflineNote: View {
    let since: Date?
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "wifi.slash")
            if let since { Text("Offline. Showing the forecast from \(since, format: .relative(presentation: .named)).") }
            else { Text("Offline. Showing the last forecast you loaded.") }
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(.white)
        .padding(.horizontal, 12).padding(.vertical, 7)
        .background(.white.opacity(0.12), in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

// A tab's big title with its controls on the same line, right side (the system's large title can't hold them).
// Pair with .tabTitleBar(title, scrolled:) so the small title fades into the bar once this scrolls away.
// Every tab's title row is the same height with the same gap under it, so switching tabs never moves the page.
struct TabTitle<Trailing: View>: View {
    let title: String
    @Binding var scrolled: Bool
    var profile = true // your photo, top right, on every tab (Alerts sits under the profile, so it leaves it off)
    @ViewBuilder var trailing: Trailing
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // The biggest text sizes: the controls get their own line under the title, so neither gets cut off.
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                                                  : AnyLayout(HStackLayout(alignment: .center, spacing: 10))
        layout {
            Text(title).font(.largeTitle.weight(.bold)).foregroundStyle(.white)
                .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
                .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: false) // the title is never cut off
                .layoutPriority(1)
                .accessibilityAddTraits(.isHeader)
            if !typeSize.isAccessibilitySize { Spacer(minLength: 12) }
            HStack(spacing: 10) { trailing; if profile { ProfileButton() } }
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .padding(.horizontal, sizeClass == .regular ? 20 : 16) // lines up with the system's large titles
        .padding(.top, -4)
        .padding(.bottom, 12)
        .onGeometryChange(for: Bool.self) { $0.frame(in: .scrollView).maxY < 0 } action: { scrolled = $0 }
    }
}

extension View {
    // The bar above a TabTitle: empty until the big title scrolls away, then the small title, like the system's.
    func tabTitleBar(_ title: String, scrolled: Bool) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title).font(.headline).foregroundStyle(.white)
                        .opacity(scrolled ? 1 : 0).animation(.easeOut(duration: 0.15), value: scrolled)
                        .accessibilityHidden(!scrolled)
                }
            }
    }

    // The capsule look for a control on a TabTitle line (a place, a pass).
    func headerPill() -> some View {
        font(.subheadline.weight(.semibold))
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(.white.opacity(0.1), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.14)))
            .contentShape(Capsule())
    }

    // A round icon button on a TabTitle line (the snow map, "+").
    func headerCircle() -> some View {
        font(.body.weight(.semibold)).foregroundStyle(.white)
            .frame(width: 38, height: 38)
            .background(.white.opacity(0.1), in: Circle())
            .overlay(Circle().strokeBorder(.white.opacity(0.14)))
            .contentShape(Circle())
    }
}

// The search box under a TabTitle: a soft capsule with a magnifier and a clear button.
struct SearchBox: View {
    let prompt: String
    @Binding var text: String
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Brand.label)
            TextField("", text: $text, prompt: Text(verbatim: prompt).foregroundStyle(Brand.muted))
                .focused($focused)
                .foregroundStyle(.white)
                .submitLabel(.search)
                .autocorrectionDisabled()
            if !text.isEmpty {
                Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Brand.label) }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
        .background(.white.opacity(0.08), in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.12)))
        .contentShape(Capsule())
        .onTapGesture { focused = true }
    }
}
