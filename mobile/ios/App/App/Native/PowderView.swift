import SwiftUI

@MainActor @Observable
final class NativeRouter {
    static let shared = NativeRouter()
    var powderPath: [String] = []
    var nearPath: [String] = []
}

// The home tab: every resort ranked by the next 7 days of snow, filtered to your pass.
struct PowderView: View {
    @State private var store = PowderStore()
    @State private var router = NativeRouter.shared
    @State private var query = ""
    @State private var results: [PowderRow] = []
    @State private var pickTick = 0

    var body: some View {
        NavigationStack(path: $router.powderPath) {
            ScrollView {
                if !query.isEmpty {
                    SearchResults(rows: results)
                } else {
                    content
                }
            }
            .background(Brand.ink)
            .navigationTitle("Powder")
            .navigationDestination(for: String.self) { slug in ResortDetailView(slug: slug) }
            .searchable(text: $query, prompt: "Find a resort")
            .task(id: query) { await search() }
            .refreshable { await store.load() }
            .task { if store.rows.isEmpty { await store.load() } }
            .sensoryFeedback(.selection, trigger: pickTick)
        }
        .tint(Brand.snow)
    }

    @ViewBuilder private var content: some View {
        VStack(spacing: 16) {
            PassChips(selected: store.pass) { choice in
                pickTick += 1
                Task { await store.choose(choice) }
            }
            .padding(.top, 4)

            switch store.phase {
            case .loading:
                ProgressView().controlSize(.large).padding(.top, 80)
            case .failed:
                ContentUnavailableView {
                    Label("No connection", systemImage: "wifi.slash")
                } description: {
                    Text("The forecast couldn't load. Check your signal and try again.")
                } actions: {
                    Button("Try again") { Task { await store.load() } }.buttonStyle(.borderedProminent)
                }
                .padding(.top, 40)
            case .loaded:
                ranking
            }
        }
        .padding(.bottom, 24)
    }

    @ViewBuilder private var ranking: some View {
        let snowing = store.rows.filter { $0.week > 0 }
        if let top = store.rows.first, top.week > 0 {
            NavigationLink(value: top.slug) { HeroCard(row: top, pass: store.pass) }
                .buttonStyle(PressStyle())
                .padding(.horizontal)
            let rest = Array(store.rows.dropFirst())
            let maxDay = store.rows.compactMap { $0.dailyIn?.max() }.max() ?? 1
            LazyVStack(spacing: 0) {
                ForEach(Array(rest.enumerated()), id: \.element.id) { index, row in
                    NavigationLink(value: row.slug) { RankRow(rank: index + 2, row: row, maxDay: maxDay) }
                        .buttonStyle(.plain)
                    if index < rest.count - 1 { Divider().overlay(Brand.line).padding(.leading, 56) }
                }
            }
            .background(Brand.card.opacity(0.5), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .padding(.horizontal)
            Text(snowing.count == store.rows.count ? "Top \(store.rows.count) by forecast snow" : "\(snowing.count) resorts with snow in the forecast")
                .font(.footnote).foregroundStyle(Brand.muted)
        } else {
            ContentUnavailableView {
                Label("A quiet week", systemImage: "sun.max")
            } description: {
                Text(store.pass == .all ? "No resort has new snow in the 7-day forecast yet. We'll show the next storm here as soon as it lines up."
                                        : "No \(store.pass.label) resort has new snow in the 7-day forecast yet.")
            }
            .padding(.top, 40)
        }
        UpdatedLine(date: store.updatedAt).padding(.horizontal)
    }

    private func search() async {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2 else { results = []; return }
        try? await Task.sleep(for: .milliseconds(250))
        guard !Task.isCancelled else { return }
        results = (try? await NativeAPI.search(q)) ?? []
    }
}

// #1 this week, big: the answer to "where's the powder?"
struct HeroCard: View {
    let row: PowderRow
    let pass: PassChoice
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(pass == .all ? "Most snow this week" : "Most snow on \(pass.label)", systemImage: "snowflake")
                    .font(.caption.weight(.bold))
                    .textCase(.uppercase)
                    .foregroundStyle(Brand.amber)
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Brand.muted)
            }
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.name).font(.title.weight(.bold)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.7)
                    Text(row.region).font(.subheadline).foregroundStyle(Brand.muted)
                }
                Spacer(minLength: 12)
                Text(row.week.inches)
                    .font(.snowNumber(64))
                    .foregroundStyle(LinearGradient(colors: [Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                    .contentTransition(.numericText())
            }
            HStack(alignment: .bottom) {
                if let days = row.dailyIn {
                    VStack(alignment: .leading, spacing: 6) {
                        SnowBars(values: days, height: 40, barWidth: 9)
                        HStack(spacing: 9 * 0.7) {
                            ForEach(Array(weekdays(days.count).enumerated()), id: \.offset) { _, d in
                                Text(d).font(.system(size: 9, weight: .semibold)).foregroundStyle(Brand.muted).frame(width: 9)
                            }
                        }
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("next 7 days").font(.caption).foregroundStyle(Brand.muted)
                    Text("\(row.three.inches) in the next 3").font(.caption.weight(.semibold)).foregroundStyle(.white)
                }
            }
        }
        .padding(20)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(colors: [Brand.snow.opacity(0.22), Brand.card], startPoint: .topLeading, endPoint: .bottomTrailing))
        }
        .overlay {
            // A big week gets falling snow.
            if row.week >= 12 && !reduceMotion {
                Snowfall(density: 22).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous)).opacity(0.45)
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Brand.snow.opacity(0.35)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Most snow this week: \(row.name), \(row.region). \(row.week) inches in the next 7 days, \(row.three) in the next 3.")
        .accessibilityHint("Shows the full forecast")
    }
}

func weekdays(_ count: Int) -> [String] {
    let f = DateFormatter()
    f.dateFormat = "EEEEE"
    return (0..<count).map { f.string(from: Calendar.current.date(byAdding: .day, value: $0, to: .now)!) }
}

struct RankRow: View {
    let rank: Int
    let row: PowderRow
    let maxDay: Double

    var body: some View {
        HStack(spacing: 12) {
            Text("\(rank)")
                .font(.snowNumber(15, weight: .bold))
                .foregroundStyle(Brand.muted)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(row.name).font(.body.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                Text(row.miles.map { "\(row.region) · \($0) mi" } ?? row.region).font(.footnote).foregroundStyle(Brand.muted).lineLimit(1)
            }
            Spacer(minLength: 8)
            if let days = row.dailyIn { SnowBars(values: days, maxValue: maxDay, height: 24, barWidth: 4) }
            Text(row.week.inches)
                .font(.snowNumber(22))
                .foregroundStyle(row.week > 0 ? Brand.snow : Brand.muted)
                .frame(minWidth: 50, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Number \(rank), \(row.name), \(row.region). \(row.week) inches in the next 7 days.")
    }
}

struct SearchResults: View {
    let rows: [PowderRow]
    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(rows) { row in
                NavigationLink(value: row.slug) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(row.name).font(.body.weight(.semibold)).foregroundStyle(.white)
                            Text(row.region).font(.footnote).foregroundStyle(Brand.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(Brand.muted)
                    }
                    .padding(.horizontal).padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Divider().overlay(Brand.line).padding(.leading)
            }
        }
    }
}
