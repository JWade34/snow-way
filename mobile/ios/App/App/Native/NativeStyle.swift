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
    static func snowNumber(_ size: CGFloat, weight: Font.Weight = .heavy) -> Font {
        .system(size: size, weight: weight, design: .rounded).monospacedDigit()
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

struct PassChips: View {
    let selected: PassChoice
    let choose: (PassChoice) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(PassChoice.allCases) { choice in
                    let on = choice == selected
                    Button { choose(choice) } label: {
                        Text(choice.label)
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .foregroundStyle(on ? Brand.ink : .white)
                            .background(on ? Brand.snow : Brand.card, in: Capsule())
                            .overlay(Capsule().strokeBorder(on ? .clear : Brand.line))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                    .accessibilityLabel(choice == .all ? "All resorts" : "\(choice.label) pass")
                }
            }
            .padding(.horizontal)
        }
    }
}

// "Updated 2 hours ago · Open-Meteo forecasts"
struct UpdatedLine: View {
    let date: Date?
    var body: some View {
        Group {
            if let date {
                Text("Updated \(date, format: .relative(presentation: .named)) · Forecasts from Open-Meteo, every 6 hours")
            } else {
                Text("Forecasts from Open-Meteo, updated every 6 hours")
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
