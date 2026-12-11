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
    @State private var scrolled = false
    @State private var selected: String? // iPad: the resort (or the snow map) on the right
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Namespace private var zoom

    // iPad: the list on the left and the chosen resort on the right, like Mail. iPhone: one screen at a time.
    var body: some View {
        if sizeClass == .regular {
            // Apple's split view, like Mail: it gives each pane its own margins and title.
            NavigationSplitView(columnVisibility: .constant(.all)) {
                list.navigationSplitViewColumnWidth(min: 420, ideal: 440, max: 480)
            } detail: {
                NavigationStack { detail(selected ?? store.rows.first?.slug) }
                    .environment(\.horizontalSizeClass, .compact) // the pane is phone-wide: the resort's one-column layout
            }
            .navigationSplitViewStyle(.balanced)
        } else {
            list
        }
    }

    // Opens a resort: on iPad in the right pane, on iPhone pushed with the zoom.
    private func open(_ slug: String) {
        if sizeClass == .regular { selected = slug } else { router.powderPath.append(slug) }
    }

    @ViewBuilder private func detail(_ slug: String?) -> some View {
        if slug == SnowMapView.route {
            SnowMapView(store: store)
        } else if let slug {
            ResortDetailView(slug: slug).id(slug)
        } else {
            ContentUnavailableView("Pick a resort", systemImage: "snowflake", description: Text("Its forecast shows here."))
        }
    }

    private var list: some View {
        NavigationStack(path: $router.powderPath) {
            ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    TabTitle(title: "Powder", scrolled: $scrolled) {
                        // The full pass pill when it fits; a shorter one when the text is big.
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 10) { passMenu(compact: false); mapButton }
                            HStack(spacing: 8) { passMenu(compact: true); mapButton }
                        }
                    }
                    SearchBox(prompt: "Find a resort", text: $query).padding(.horizontal)
                }
                .id("top") // tapping the tab again scrolls here
                .readableColumn()
                .padding(.bottom, 12)
                if !query.isEmpty {
                    SearchResults(rows: results, open: sizeClass == .regular ? { selected = $0 } : nil)
                } else {
                    content
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .snowWayTabReselected)) { note in
                guard note.object as? Int == 0 else { return }
                if router.powderPath.isEmpty && (note.userInfo?["wasDeep"] as? Bool) != true {
                    withAnimation(.snappy) { proxy.scrollTo("top", anchor: .top) }
                } else {
                    router.powderPath = []
                }
            }
            }
            .background(Brand.ink)
            .tabTitleBar("Powder", scrolled: scrolled)
            .navigationSplitViewColumnWidth(440) // iPad: the list column (no effect on iPhone)
            .toolbar(removing: .sidebarToggle)
            .navigationDestination(for: String.self) { slug in
                if slug == SnowMapView.route { SnowMapView(store: store) }
                else if slug.hasPrefix("open:") { ResortDetailView(slug: String(slug.dropFirst(5))) }
                else { ResortDetailView(slug: slug).zoomDestination(slug, in: zoom) }
            }
            .task(id: query) { await search() }
            .onReceive(NotificationCenter.default.publisher(for: .snowWayPassChanged)) { _ in Task { await store.follow() } }
            .refreshable { await store.load(force: true) }
            .onAppear { Analytics.screen("powder") }
            .task {
                // Always ask: load() shows the saved copy at once and only goes to the server when a newer forecast is
                // due (a 304 when nothing changed). 2.0 skipped this once a copy existed, so the list could stay days old.
                await store.load()
                #if DEBUG
                if ProcessInfo.processInfo.environment["SNOWWAY_MAP"] != nil { router.powderPath = [SnowMapView.route] }
                // Recording the zoom: SNOWWAY_TAP_HERO=2 opens the top resort 2 seconds after the list loads.
                if let wait = ProcessInfo.processInfo.environment["SNOWWAY_TAP_HERO"].flatMap(Double.init), let top = store.rows.first {
                    try? await Task.sleep(for: .seconds(wait))
                    router.powderPath.append(top.slug)
                    // ...and SNOWWAY_POP=3 comes back 3 seconds later (checks the snow pile stays put).
                    if let back = ProcessInfo.processInfo.environment["SNOWWAY_POP"].flatMap(Double.init) {
                        try? await Task.sleep(for: .seconds(back))
                        router.powderPath.removeAll()
                    }
                }
                #endif
            }
            .sensoryFeedback(.selection, trigger: pickTick)
            // Back online, or back in the app: refresh a list that's showing its saved copy.
            .onReceive(NotificationCenter.default.publisher(for: .snowWayReconnect)) { _ in
                if store.offline { Task { await store.load() } }
            }
            .onChange(of: scenePhase) { _, phase in if phase == .active { Task { await store.load() } } } // back in the app
        }
        .tint(.white)
    }

    @ViewBuilder private var content: some View {
        VStack(spacing: 16) {
            switch store.phase {
            case .loading:
                VStack(spacing: 16) {
                    LoadingBlock(height: 210, radius: 28)
                    LoadingRows()
                }
                .padding(.horizontal)
                .transition(.opacity)
            case .failed:
                WaitingForConnection(rows: 6) { await store.load() }
            case .loaded:
                if store.offline { OfflineNote(since: store.updatedAt) }
                ranking
            }
        }
        .padding(.bottom, 24)
        .readableColumn()
    }

    // Your pass, on the title line: every resort, or only the ones your pass covers.
    private var mapButton: some View {
        Button { open(SnowMapView.route) } label: { Image(systemName: "map").headerCircle() }
            .buttonStyle(.plain)
            .accessibilityLabel("Snow map")
    }

    private func passMenu(compact: Bool) -> some View {
        PassMenu(selected: store.pass, compact: compact) { choice in
            pickTick += 1
            Analytics.capture("pass_picked", ["new_pass": choice.rawValue, "placement": "powder"])
            Task { await store.choose(choice) }
        }
    }

    @ViewBuilder private var ranking: some View {
        let snowing = store.rows.filter { $0.week > 0 }
        if let top = store.rows.first, top.week > 0 {
            HeroCard(row: top, pass: store.pass) { open(top.slug) }
                .zoomSource(top.slug, in: zoom, radius: 28)
                .snowPile(top.mood.pileDepth, radius: 28) // outside the zoom's clip, so it can sit on top
                .padding(.top, top.mood.pileDepth * 0.5)
                .padding(.horizontal)
            let rest = Array(store.rows.dropFirst())
            let maxDay = store.rows.compactMap { $0.dailyIn?.max() }.max() ?? 1
            // The list in two parts with the email card between them, partway down (it goes away after signup).
            let split = min(4, rest.count)
            rankList(Array(rest.prefix(split)), start: 2, maxDay: maxDay)
            if rest.count > split {
                PowderEmailCard()
                rankList(Array(rest.dropFirst(split)), start: 2 + split, maxDay: maxDay)
            } else {
                PowderEmailCard()
            }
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

    private func rankList(_ rows: [PowderRow], start: Int, maxDay: Double) -> some View {
        LazyVStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                Button { open(row.slug) } label: { RankRow(rank: index + start, row: row, maxDay: maxDay) }
                    .buttonStyle(.plain)
                    .background(sizeClass == .regular && (selected ?? store.rows.first?.slug) == row.slug ? Color.white.opacity(0.08) : .clear)
                    .zoomSource(row.slug, in: zoom)
                if index < rows.count - 1 { Divider().overlay(.white.opacity(0.1)).padding(.leading, 56) }
            }
        }
        .glassCard(22)
        .padding(.horizontal)
    }

    private func search() async {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2 else { results = []; return }
        try? await Task.sleep(for: .milliseconds(250))
        guard !Task.isCancelled else { return }
        results = (try? await NativeAPI.search(q)) ?? []
    }
}

// #1 this week, big: the answer to "where's the powder?" The sky behind it matches the week's weather, and you can
// drag across the bars to see each day. Tap anywhere else to open the forecast.
struct HeroCard: View {
    let row: PowderRow
    let pass: PassChoice
    let open: () -> Void
    @State private var selected: SnowDay?
    @State private var pressed = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var days: [SnowDay] {
        (row.dailyIn ?? []).enumerated().map { i, v in
            SnowDay(date: Calendar.current.date(byAdding: .day, value: i, to: Calendar.current.startOfDay(for: .now))!, inches: v)
        }
    }

    private var mood: SkyMood { row.mood }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label(pass == .all ? "Most snow this week" : "Most snow on \(pass.label)", systemImage: "snowflake")
                    .font(.caption.weight(.bold))
                    .textCase(.uppercase)
                    .foregroundStyle(Brand.label)
                Spacer()
                if !typeSize.isAccessibilitySize { Text(mood.name).font(.caption.weight(.bold)).foregroundStyle(Brand.label) }
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Brand.label)
            }
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(alignment: .lastTextBaseline))
            layout {
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.name).font(.title.weight(.bold)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.7)
                    Text(selected.map { $0.date.formatted(.dateTime.weekday(.wide)) } ?? row.region)
                        .font(.subheadline.weight(selected == nil ? .regular : .semibold))
                        .foregroundStyle(selected == nil ? Brand.label : .white)
                }
                if !typeSize.isAccessibilitySize { Spacer(minLength: 12) }
                VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 0) {
                    Group {
                        if let selected { Text(selected.inches.inchesText).contentTransition(.numericText(value: selected.inches)) }
                        else { Text(row.week.inches).contentTransition(.numericText()) }
                    }
                    .font(.snowNumber(68))
                    .foregroundStyle(LinearGradient(colors: [.white, Brand.ice, Brand.snow], startPoint: .top, endPoint: .bottom))
                    .shadow(color: Brand.snow.opacity(0.35), radius: 18, y: 4)
                    Text(selected == nil ? "next 7 days" : "that day").font(.caption.weight(.semibold)).foregroundStyle(Brand.label)
                }
            }
            if !days.isEmpty {
                SnowChart(days: days, selected: $selected, height: 64, showAxes: false)
            }
        }
        .padding(20)
        .background {
            SkyBackground(mood: mood, height: 320)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.14)))
        .shadow(color: .black.opacity(0.4), radius: 24, y: 12)
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .scaleEffect(pressed ? 0.98 : 1)
        .animation(.snappy(duration: 0.18), value: pressed)
        .animation(.snappy(duration: 0.2), value: selected)
        .onTapGesture { open() }
        .onLongPressGesture(minimumDuration: 0.5, pressing: { pressed = $0 }, perform: {})
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Most snow this week: \(row.name), \(row.region). \(row.week) inches in the next 7 days, \(row.three) in the next 3.")
        .accessibilityHint("Shows the full forecast")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { open() }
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
    var pinned = false // the place you picked on Near me: a pin instead of a rank
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if pinned { Image(systemName: "mappin.circle.fill").font(.title3).foregroundStyle(Brand.snow) }
                else { Text("\(rank)").font(.snowNumber(15, weight: .bold)).foregroundStyle(Brand.muted) }
            }
            .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(row.name).font(.body.weight(.semibold)).foregroundStyle(.white).lineLimit(typeSize.isAccessibilitySize ? 3 : 2) // wraps, never cut off
                Text(row.miles.map { "\(row.region) · \($0) mi" } ?? row.region).font(.footnote).foregroundStyle(Brand.muted).lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
            }
            Spacer(minLength: 8)
            if let days = row.dailyIn, !typeSize.isAccessibilitySize { SnowBars(values: days, maxValue: maxDay, height: 24, barWidth: 4) }
            Text(row.week.inches)
                .font(.snowNumber(22))
                .foregroundStyle(row.week > 0 ? Brand.snow : Brand.muted)
                .frame(minWidth: 50, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(pinned ? "Your mountain" : "Number \(rank)"), \(row.name), \(row.region). \(row.week) inches in the next 7 days.")
    }
}

struct SearchResults: View {
    let rows: [PowderRow]
    var open: ((String) -> Void)? = nil // iPad: show the resort in the right pane instead of pushing
    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(rows) { row in
                let label = HStack {
                        VStack(alignment: .leading) {
                            Text(row.name).font(.body.weight(.semibold)).foregroundStyle(.white)
                            Text(row.region).font(.footnote).foregroundStyle(Brand.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(Brand.muted)
                    }
                    .padding(.horizontal).padding(.vertical, 12)
                    .contentShape(Rectangle())
                if let open {
                    Button { open(row.slug) } label: { label }.buttonStyle(.plain)
                } else {
                    NavigationLink(value: SnowMapView.plain(row.slug)) { label }.buttonStyle(.plain)
                }
                Divider().overlay(Brand.line).padding(.leading)
            }
        }
    }
}
