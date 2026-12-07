import WidgetKit
import CoreLocation
import CoreMotion
import Foundation
import HealthKit

// A ski or snowboard day, saved on the phone (and to Apple Health). The numbers are the TrackingKit segmenter's.
struct SkiDay: Codable, Identifiable, Hashable {
    enum Sport: String, Codable, CaseIterable { case ski, snowboard
        var label: String { self == .ski ? "Ski" : "Snowboard" }
        var symbol: String { self == .ski ? "figure.skiing.downhill" : "figure.snowboarding" }
    }
    struct Run: Codable, Hashable {
        let start: Date
        let end: Date
        let verticalM: Double
        let topSpeedMS: Double
        let distanceM: Double
        var name: String? = nil       // the trail, from the resort's map ("Riva Ridge")
        var difficulty: String? = nil // OpenStreetMap's: novice, easy, intermediate, advanced, expert, freeride
        var lift: String? = nil       // the lift ridden just before it
    }
    let id: UUID
    let sport: Sport
    let start: Date
    var end: Date
    var resort: String?
    var resortSlug: String?
    var runs: [Run]
    var lifts: Int
    var verticalM: Double
    var topSpeedMS: Double
    var skiDistanceM: Double
    var timeOnRunsS: Double
    var timeOnLiftsS: Double
    var timeInLinesS: Double
    var route: [[Double]] // [lat, lng], about one point per 10 seconds, for the map
    var savedToHealth = false
    var paths: [SkiPath]? = nil // the day as colored pieces (runs, lifts, the rest), for the map (2.1)
    var movedM: Double? = nil   // every meter you moved all day, runs or not
    var peakElevationM: Double? = nil // highest point of the day, above sea level
    var timeline: [Block]? = nil      // the day in order: runs, lifts, lines, rest (for the day bar)
    var rodeWith: [String]? = nil     // crew members who skied the same resort at the same time
    var sharedWithCrews: Bool? = nil  // its totals reached your crews (retried until they do)
    var tags: [Tag]? = nil            // friends you tagged by text (snowway.app/r/…), joined once they open it in the app
    var taggedBy: String? = nil       // added from a friend's tag: their numbers, not recorded on this phone
    var taggedRuns: Int? = nil        // that friend's run count (no runs of its own)
    var tagToken: String? = nil       // the tag it came from, so opening the link again never adds it twice
    var runCount: Int { taggedRuns ?? runs.count }
    struct Tag: Codable, Hashable {
        let name: String
        let token: String
        var joined: Bool? = nil
        var joinedName: String? = nil
    }
    struct Block: Codable, Hashable {
        let kind: String // run, lift, liftLine, idle, transport
        let start: Date
        let end: Date
    }
}

// A piece of the day for the map: what it was, and its points ([lat, lng], about every 3 seconds).
struct SkiPath: Codable, Hashable {
    let kind: String // "run", "lift", "liftLine", "idle", "transport"
    let points: [[Double]]
}

// Feet and mph in the US, meters and km/h elsewhere (Settings can say otherwise later).
enum Units {
    static var imperial: Bool { Locale.current.measurementSystem != .metric }
    static func vertical(_ m: Double) -> String {
        imperial ? "\(Int((m * 3.28084).rounded()).formatted()) ft" : "\(Int(m.rounded()).formatted()) m"
    }
    static func verticalNumber(_ m: Double) -> String { Int((imperial ? m * 3.28084 : m).rounded()).formatted() }
    static var verticalUnit: String { imperial ? "ft" : "m" }
    static func speed(_ ms: Double) -> String { "\(Int((imperial ? ms * 2.23694 : ms * 3.6).rounded())) \(imperial ? "mph" : "km/h")" }
    static func speedNumber(_ ms: Double) -> String { "\(Int((imperial ? ms * 2.23694 : ms * 3.6).rounded()))" }
    static var speedUnit: String { imperial ? "mph" : "km/h" }
    // Big totals, short: 132.7K ft, 40.4K m (under 10,000 in full).
    static func shortVertical(_ m: Double) -> String {
        let v = imperial ? m * 3.28084 : m
        return v < 10_000 ? "\(Int(v.rounded()).formatted()) \(verticalUnit)" : String(format: "%.1fK %@", v / 1000, verticalUnit)
    }
    static func distance(_ m: Double) -> String { imperial ? String(format: "%.1f mi", m / 1609.34) : String(format: "%.1f km", m / 1000) }
    static func duration(_ s: Double) -> String {
        let m = Int(s / 60)
        return m >= 60 ? "\(m / 60)h \(m % 60)m" : "\(m)m"
    }
}

// The days on this phone: a small JSON file next to each day's raw recording, in Application Support (backed up with
// the phone; never iCloud Drive, per Apple's health data rule). Readable while locked after the first unlock.
enum SkiDayStore {
    static var folder: URL {
        let url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Tracking", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
    private static var file: URL { folder.appendingPathComponent("days.json") }
    static func rawLog(_ id: UUID) -> URL { folder.appendingPathComponent("\(id.uuidString).swlog") }

    static func all() -> [SkiDay] {
        guard let data = try? Data(contentsOf: file) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return ((try? decoder.decode([SkiDay].self, from: data)) ?? []).sorted { $0.start > $1.start }
    }

    static func save(_ day: SkiDay) {
        var days = all().filter { $0.id != day.id }
        days.append(day)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(days) {
            try? data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
        publishSeason()
    }

    static func delete(_ day: SkiDay) {
        let days = all().filter { $0.id != day.id }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(days) { try? data.write(to: file, options: .atomic) }
        try? FileManager.default.removeItem(at: rawLog(day.id))
        publishSeason()
    }

    // This season's totals for the Season widget (it can't read this folder). Called after every change and at launch.
    static func publishSeason() {
        let start = SeasonSummary.seasonStart(.now)
        let season = all().filter { $0.start >= start } // newest first
        let summary = SeasonSummary(season: SeasonSummary.label(start), days: season.count,
                                    verticalText: Units.shortVertical(season.reduce(0) { $0 + $1.verticalM }),
                                    mountains: Set(season.compactMap(\.resort)).count,
                                    lastResort: season.first?.resort, lastDate: season.first?.start,
                                    bars: season.prefix(12).reversed().map(\.verticalM))
        summary.save()
        WidgetCenter.shared.reloadTimelines(ofKind: SeasonSummary.widgetKind)
    }
}

// Records a day: GPS, the barometer and motion, about once a second, written to disk as they come (a crash or a dead
// battery loses seconds, not the day), and measured live with the same code that measures the saved day.
// Keeps running in a pocket with the phone locked (background location, "when in use" only, never "always").
@MainActor @Observable
final class TrackRecorder: NSObject, CLLocationManagerDelegate {
    static let shared = TrackRecorder()

    enum State: Equatable { case idle, recording, finishing }
    private(set) var state: State = .idle
    private(set) var sport: SkiDay.Sport = .ski
    private(set) var startedAt: Date?
    private(set) var stats: DayStats?
    private(set) var now: Segmenter.Kind = .idle // what you're doing right now
    private(set) var lastDay: SkiDay?            // the day just finished, for the summary
    private(set) var permissionProblem: String?
    private(set) var paths: [SkiPath] = [] // the day so far, for the live map
    private(set) var movedM: Double = 0          // distance moved so far, so the screen counts up from the first steps
    private(set) var elevationM: Double?         // where you are now, above sea level
    private(set) var resort: (name: String, slug: String)? // the mountain you're at (nearest within 20 miles)
    private(set) var resortMap: ResortTrailMap?  // its lifts and trails, drawn under the live map
    private var lookingUpResort = false

    private let manager = CLLocationManager()
    // Made only when a day starts: on some iOS versions just creating these can show the motion prompt.
    private var altimeter: CMAltimeter?
    private var motion: CMMotionActivityManager?
    private var background: AnyObject? // CLBackgroundActivitySession on iOS 17+
    private var samples: [Sample] = []
    private var writer: RawLogWriter?
    private var dayID = UUID()
    private var baro: Double = .nan
    private var motionCode: Sample.Motion = .unknown
    private var lastMeasure = Date.distantPast

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = kCLDistanceFilterNone
        manager.pausesLocationUpdatesAutomatically = false
        resumeIfInterrupted()
    }

    var locationAllowed: Bool { [.authorizedWhenInUse, .authorizedAlways].contains(manager.authorizationStatus) }
    var locationUndecided: Bool { manager.authorizationStatus == .notDetermined }

    func askLocation() { manager.requestWhenInUseAuthorization() }

    func start(_ sport: SkiDay.Sport) {
        guard state == .idle else { return }
        guard locationAllowed else { permissionProblem = "Location is off for SnowWay. Turn it on in Settings to record."; return }
        permissionProblem = nil
        self.sport = sport
        dayID = UUID()
        samples = []
        stats = nil
        movedM = 0
        elevationM = nil
        resort = nil
        resortMap = nil
        paths = []
        now = .idle
        startedAt = .now
        writer = try? RawLogWriter(url: SkiDayStore.rawLog(dayID))
        UserDefaults.standard.set(dayID.uuidString, forKey: "snowway.track.active")
        UserDefaults.standard.set(sport.rawValue, forKey: "snowway.track.sport")
        UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: "snowway.track.start")
        beginSensors()
        state = .recording
        Analytics.capture("ski_day_started", ["sport": sport.rawValue])
    }

    private var sensorsOn = false

    private func beginSensors() {
        sensorsOn = true
        manager.activityType = .fitness // set only now: fitness mode uses the motion chip, which asks for motion access
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.startUpdatingLocation()
        if #available(iOS 17.0, *) { background = CLBackgroundActivitySession() }
        if CMAltimeter.isRelativeAltitudeAvailable() {
            let altimeter = CMAltimeter()
            self.altimeter = altimeter
            altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] data, _ in
                guard let data else { return }
                MainActor.assumeIsolated { self?.baro = data.relativeAltitude.doubleValue }
            }
        }
        if CMMotionActivityManager.isActivityAvailable() {
            let motion = CMMotionActivityManager()
            self.motion = motion
            motion.startActivityUpdates(to: .main) { [weak self] a in
                guard let a else { return }
                let code: Sample.Motion = a.automotive ? .automotive : a.cycling ? .cycling : a.running ? .running
                    : a.walking ? .walking : a.stationary ? .stationary : .unknown
                MainActor.assumeIsolated { self?.motionCode = code }
            }
        }
    }

    // The app was closed mid-day (the system, a crash, a reboot): pick the same day back up from its raw log.
    private func resumeIfInterrupted() {
        guard let idString = UserDefaults.standard.string(forKey: "snowway.track.active"), let id = UUID(uuidString: idString),
              let data = try? Data(contentsOf: SkiDayStore.rawLog(id)), let old = try? RawLog.decode(data) else { return }
        dayID = id
        sport = SkiDay.Sport(rawValue: UserDefaults.standard.string(forKey: "snowway.track.sport") ?? "") ?? .ski
        startedAt = Date(timeIntervalSince1970: UserDefaults.standard.double(forKey: "snowway.track.start"))
        samples = old
        writer = try? RawLogWriter(url: SkiDayStore.rawLog(id))
        state = .recording
        measure(force: true)
        if locationAllowed { beginSensors() }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let fixes = locations.map { ($0.timestamp.timeIntervalSince1970, $0.coordinate.latitude, $0.coordinate.longitude,
                                     $0.horizontalAccuracy, $0.altitude, $0.speed, $0.speedAccuracy, $0.course) }
        Task { @MainActor in
            guard self.state == .recording else { return }
            for f in fixes {
                let s = Sample(time: f.0, lat: f.1, lng: f.2, horizontalAccuracy: f.3, gpsAltitude: f.4, speed: f.5,
                               speedAccuracy: f.6, course: f.7, baroAltitude: self.baro, motion: self.motionCode)
                self.samples.append(s)
                self.writer?.append(s)
            }
            self.measure()
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in if self.locationAllowed { self.permissionProblem = nil } }
    }

    // The live numbers: the whole day so far through the segmenter, every 5 seconds (a 7-hour day takes a few ms).
    private func measure(force: Bool = false) {
        guard force || Date.now.timeIntervalSince(lastMeasure) >= 5, samples.count > 2 else { return }
        lastMeasure = .now
        let result = Segmenter.segment(samples)
        stats = DayStats(result, samples: samples)
        now = result.segments.last?.kind ?? .idle
        paths = Self.paths(result, samples)
        movedM = Self.moved(samples, result)
        let recent = samples.suffix(10).filter(\.hasGoodFix).map(\.gpsAltitude).sorted()
        if !recent.isEmpty { elevationM = recent[recent.count / 2] }
        if resort == nil, !lookingUpResort, let fix = samples.last(where: \.hasGoodFix) { findResort(fix.lat, fix.lng) }
        SkiDayActivity.update(stats: stats, now: now, sport: sport, started: startedAt ?? .now, resort: resort?.name, movedM: movedM)
    }

    // Which mountain you're at, from the first good fix, and its trail map (kept on the phone for no-signal days).
    // Tries again on later measures if there was no signal or no resort yet (you started recording in the car).
    private func findResort(_ lat: Double, _ lng: Double) {
        lookingUpResort = true
        Task {
            defer { lookingUpResort = false }
            guard let near = try? await NativeAPI.powder(pass: nil, near: (lat, lng), nearest: true, limit: 1).resorts.first,
                  (near.miles ?? 99) <= 20, state == .recording else {
                try? await Task.sleep(for: .seconds(60)) // don't ask again on every measure
                return
            }
            resort = (near.name, near.slug)
            resortMap = await ResortTrailMap.load(near.slug)
        }
    }

    // Names each run (the trail you spent most of it on) and the lift you rode before it.
    static func namedRuns(_ r: Segmenter.Result, _ samples: [Sample], map: ResortTrailMap?) -> [SkiDay.Run] {
        let trails = map?.trailLines ?? [], lifts = map?.liftLines ?? []
        func track(_ s: Segmenter.Segment) -> [(lat: Double, lng: Double)] {
            let step = max(1, (s.end - s.start) / 60) // about 60 points is plenty to vote
            return stride(from: s.start, through: s.end, by: step).map { samples[$0] }.filter(\.hasGoodFix).map { ($0.lat, $0.lng) }
        }
        var lastLift: String?
        var out: [SkiDay.Run] = []
        for seg in r.segments {
            if seg.kind == .lift { lastLift = lifts.isEmpty ? nil : TrailNamer.name(track(seg), among: lifts, reach: 30)?.name }
            guard seg.kind == .run else { continue }
            let match = trails.isEmpty ? nil : TrailNamer.name(track(seg), among: trails)
            out.append(.init(start: Date(timeIntervalSince1970: seg.startTime), end: Date(timeIntervalSince1970: seg.endTime),
                             verticalM: seg.vertical, topSpeedMS: seg.topSpeed, distanceM: seg.distance,
                             name: match?.name, difficulty: match?.detail, lift: lastLift))
            lastLift = nil
        }
        return out
    }

    // The day's high point from GPS altitude (a 9-sample median, so one bad reading can't set it).
    static func peak(_ samples: [Sample]) -> Double? {
        let alts = samples.filter(\.hasGoodFix).map(\.gpsAltitude)
        guard alts.count >= 9 else { return alts.max() }
        return Segmenter.median(alts, radius: 4).max()
    }

    // Distance moved: only steps of 15 m or more from the last counted point, so GPS drift while standing adds nothing.
    // Time in a car (the drive up the canyon) doesn't count: it's distance on your feet, skis or a lift.
    static func moved(_ samples: [Sample], _ r: Segmenter.Result) -> Double {
        var driving = [Bool](repeating: false, count: samples.count)
        for seg in r.segments where seg.kind == .transport { for i in seg.start...seg.end { driving[i] = true } }
        var total = 0.0
        var anchor: Sample?
        for (i, s) in samples.enumerated() where s.hasGoodFix {
            if driving[i] { anchor = nil; continue }
            guard let a = anchor else { anchor = s; continue }
            let d = groundDistance((a.lat, a.lng), (s.lat, s.lng))
            if d >= 15 { total += d; anchor = s }
        }
        return total
    }

    // The day as colored pieces for the map, about one point every 3 seconds (only good GPS fixes).
    static func paths(_ r: Segmenter.Result, _ samples: [Sample]) -> [SkiPath] {
        r.segments.map { seg in
            let pts = stride(from: seg.start, through: seg.end, by: 3).map { samples[$0] }.filter(\.hasGoodFix).map { [$0.lat, $0.lng] }
            return SkiPath(kind: seg.kind.rawValue, points: pts)
        }
        .filter { $0.points.count > 1 }
    }

    // Ends the day: the final measure, save it on the phone, then to Apple Health.
    func stop(resortName: String?, resortSlug: String?) async {
        guard state == .recording else { return }
        state = .finishing
        if sensorsOn { // stopping sensors that never started can itself make iOS ask for motion access
            manager.stopUpdatingLocation()
            manager.allowsBackgroundLocationUpdates = false
            altimeter?.stopRelativeAltitudeUpdates()
            motion?.stopActivityUpdates()
            altimeter = nil
            motion = nil
            sensorsOn = false
        }
        if #available(iOS 17.0, *) { (background as? CLBackgroundActivitySession)?.invalidate() }
        background = nil
        writer?.flush()
        writer = nil
        UserDefaults.standard.removeObject(forKey: "snowway.track.active")

        let result = Segmenter.segment(samples)
        let s = DayStats(result, samples: samples)
        let resortName = resortName ?? resort?.name, resortSlug = resortSlug ?? resort?.slug
        var map = resortMap
        if map == nil, let resortSlug { map = await ResortTrailMap.load(resortSlug) }
        let route = stride(from: 0, to: samples.count, by: 10).map { [samples[$0].lat, samples[$0].lng] }
        var day = SkiDay(id: dayID, sport: sport, start: startedAt ?? .now, end: max(.now, Date(timeIntervalSince1970: samples.last?.time ?? 0)), resort: resortName, resortSlug: resortSlug,
                         runs: Self.namedRuns(result, samples, map: map),
                         lifts: s.lifts, verticalM: s.vertical, topSpeedMS: s.topSpeed, skiDistanceM: s.skiDistance,
                         timeOnRunsS: s.timeOnRuns, timeOnLiftsS: s.timeOnLifts, timeInLinesS: s.timeInLines, route: route,
                         paths: Self.paths(result, samples), movedM: Self.moved(samples, result),
                         peakElevationM: Self.peak(samples),
                         timeline: result.segments.map { .init(kind: $0.kind.rawValue, start: Date(timeIntervalSince1970: $0.startTime),
                                                               end: Date(timeIntervalSince1970: $0.endTime)) })
        SkiDayStore.save(day)
        Analytics.capture("ski_day_ended", ["sport": sport.rawValue, "runs": s.runs, "minutes": Int(s.dayLength / 60)])
        SkiDayActivity.end()
        if await SkiHealth.save(day, samples: samples) {
            day.savedToHealth = true
            SkiDayStore.save(day)
        }
        if let rode = await CrewDays.share(day) { day.rodeWith = rode; day.sharedWithCrews = true; SkiDayStore.save(day) }
        lastDay = day
        samples = []
        stats = nil
        state = .idle
    }

    func clearLastDay() { lastDay = nil }

    #if DEBUG
    // SNOWWAY_REPLAY=1 (screenshots and testing without a mountain): a made-up day of 4 laps plays in at 30x.
    func replayDemo() {
        guard state == .idle else { return }
        sport = .ski
        dayID = UUID()
        startedAt = .now
        samples = []
        state = .recording
        let day = DemoDay.make(laps: 4)
        Task {
            for chunk in stride(from: 0, to: day.count, by: 30) {
                guard state == .recording else { return }
                samples.append(contentsOf: day[chunk..<min(chunk + 30, day.count)])
                measure(force: true)
                try? await Task.sleep(for: .milliseconds(33))
            }
            if ProcessInfo.processInfo.environment["SNOWWAY_REPLAY"] == "end" { await stop(resortName: "Alta", resortSlug: "alta") }
        }
    }
    #endif
}

// Saves a finished day to Apple Health: a Downhill Skiing or Snowboarding workout with its route, ski distance and
// vertical, the way Apple's own Workout app does. Returns false if Health is off or the save fails (the day stays here).
enum SkiHealth {
    static let store = HKHealthStore()
    static var available: Bool { HKHealthStore.isHealthDataAvailable() }

    static var shareTypes: Set<HKSampleType> {
        [HKObjectType.workoutType(), HKSeriesType.workoutRoute(), HKQuantityType(.distanceDownhillSnowSports)]
    }
    // Only what the tracker uses today. Heart rate, HRV and sleep are asked for later, by the body data feature itself,
    // when the person turns it on (fewer switches now, and Apple asks apps to request only what they use).
    static var readTypes: Set<HKObjectType> {
        [HKObjectType.workoutType(), HKSeriesType.workoutRoute()]
    }

    static func requestAccess() async -> Bool {
        guard available else { return false }
        do { try await store.requestAuthorization(toShare: shareTypes, read: readTypes); return true } catch { return false }
    }

    static func save(_ day: SkiDay, samples: [Sample]) async -> Bool {
        guard available, store.authorizationStatus(for: .workoutType()) == .sharingAuthorized, day.end > day.start else { return false }
        let config = HKWorkoutConfiguration()
        config.activityType = day.sport == .ski ? .downhillSkiing : .snowboarding
        config.locationType = .outdoor
        let builder = HKWorkoutBuilder(healthStore: store, configuration: config, device: .local())
        do {
            try await builder.beginCollection(at: day.start)
            let distance = day.runs.map { run in
                HKQuantitySample(type: HKQuantityType(.distanceDownhillSnowSports), quantity: HKQuantity(unit: .meter(), doubleValue: run.distanceM),
                                 start: run.start, end: max(run.end, run.start.addingTimeInterval(1)))
            }
            if !distance.isEmpty { try await builder.addSamples(distance) }
            // Each run is a segment, the way Apple's Workout app marks runs.
            let events = day.runs.map { HKWorkoutEvent(type: .segment, dateInterval: DateInterval(start: $0.start, end: max($0.end, $0.start)), metadata: nil) }
            if !events.isEmpty { try await builder.addWorkoutEvents(events) }
            try await builder.addMetadata([
                HKMetadataKeyElevationDescended: HKQuantity(unit: .meter(), doubleValue: day.verticalM),
                HKMetadataKeyMaximumSpeed: HKQuantity(unit: .meter().unitDivided(by: .second()), doubleValue: day.topSpeedMS),
                HKMetadataKeyIndoorWorkout: false,
                "app.snowway.runs": day.runCount,
            ])
            try await builder.endCollection(at: day.end)
            guard let workout = try await builder.finishWorkout() else { return false } // iOS 26.4 can return nil: keep the day here
            let route = HKWorkoutRouteBuilder(healthStore: store, device: .local())
            let points = samples.filter(\.hasGoodFix).map {
                CLLocation(coordinate: .init(latitude: $0.lat, longitude: $0.lng), altitude: $0.gpsAltitude, horizontalAccuracy: $0.horizontalAccuracy,
                           verticalAccuracy: 10, course: $0.course, speed: $0.speed, timestamp: Date(timeIntervalSince1970: $0.time))
            }
            if !points.isEmpty {
                try await route.insertRouteData(points)
                _ = try await route.finishRoute(with: workout, metadata: nil)
            }
            return true
        } catch {
            return false
        }
    }
}

#if DEBUG
// A made-up day for screenshots and testing anywhere: laps with lift lines, chairs and runs, with GPS noise.
enum DemoDay {
    // Real Alta geometry from its OpenStreetMap trail map: Collins from the mid-station to the top, then down Mambo
    // or Spring Valley back to the mid-station. The runs should come out named, with "from Collins".
    static let collins: [(Double, Double)] = [(40.58089, -111.63797), (40.57254, -111.63175)]
    static let mambo: [(Double, Double)] = [(40.5718, -111.6316), (40.57174, -111.63228), (40.57185, -111.63242), (40.57299, -111.63262),
        (40.57305, -111.63273), (40.57306, -111.63292), (40.57296, -111.63354), (40.57261, -111.63412), (40.57242, -111.63468),
        (40.57247, -111.63489), (40.57486, -111.63607), (40.57599, -111.63652), (40.5764, -111.6368), (40.57679, -111.63732),
        (40.57731, -111.63783), (40.5778, -111.63805), (40.58086, -111.63812)]
    static let springValley: [(Double, Double)] = [(40.57254, -111.63432), (40.57298, -111.63464), (40.57375, -111.63469),
        (40.57481, -111.63525), (40.57696, -111.63591), (40.57746, -111.63615), (40.57844, -111.63621), (40.5789, -111.63662),
        (40.57906, -111.63718), (40.58014, -111.63772), (40.58069, -111.63812)]

    static func make(laps: Int) -> [Sample] {
        var out: [Sample] = []
        var t = Date.now.timeIntervalSince1970, alt = 0.0
        var here = collins[0]
        func meters(_ a: (Double, Double), _ b: (Double, Double)) -> Double { groundDistance((a.0, a.1), (b.0, b.1)) }
        func sample(_ p: (Double, Double), _ speed: Double, _ m: Sample.Motion) {
            out.append(Sample(time: t, lat: p.0 + Double.random(in: -0.00003...0.00003), lng: p.1 + Double.random(in: -0.00003...0.00003),
                              horizontalAccuracy: 6, gpsAltitude: 2600 + alt + Double.random(in: -6...6),
                              speed: speed + Double.random(in: -0.3...0.3), speedAccuracy: 0.8,
                              baroAltitude: alt + Double.random(in: -0.3...0.3), motion: m))
        }
        func stay(_ seconds: Int, _ m: Sample.Motion) { for _ in 0..<seconds { t += 1; sample(here, 0.2, m) } }
        // Moves along a line at a speed, climbing or dropping `vertical` meters in total.
        func follow(_ line: [(Double, Double)], speed: Double, vertical: Double) {
            let legs = zip(line, line.dropFirst()).map { meters($0, $1) }
            let total = legs.reduce(0, +), seconds = Int(total / speed)
            for k in 1...seconds {
                t += 1; alt += vertical / Double(seconds)
                var d = total * Double(k) / Double(seconds), i = 0
                while i < legs.count - 1 && d > legs[i] { d -= legs[i]; i += 1 }
                let f = legs[i] > 0 ? min(1, d / legs[i]) : 1
                here = (line[i].0 + (line[i + 1].0 - line[i].0) * f, line[i].1 + (line[i + 1].1 - line[i].1) * f)
                sample(here, speed, .unknown)
            }
        }
        for i in 0..<laps {
            stay(150, .stationary)                          // lift line
            follow(collins, speed: 4.5, vertical: 380)      // Collins up
            stay(40, .walking)                              // off the chair
            follow(i % 2 == 0 ? mambo : springValley, speed: 10 + Double(i), vertical: -380)
            here = collins[0]
        }
        return out
    }
}

// SNOWWAY_DEMO_SEASON=1 (screenshots only): fills an empty phone with a believable season. One real Alta day from the
// replay (so the map, runs and trail names are the tracker's own output), then copies of it moved to other resorts
// and dates with their own totals. Never shared with crews, and only when the phone has no days of its own.
enum DemoSeason {
    static let resorts: [(String, String, Double, Double)] = [
        ("Alta", "alta", 40.5884, -111.6386), ("Snowbird", "snowbird", 40.5810, -111.6566),
        ("Brighton", "brighton", 40.5980, -111.5832), ("Park City", "park-city", 40.6514, -111.5080),
        ("Jackson Hole", "jackson-hole", 43.5875, -110.8279), ("Big Sky", "big-sky", 45.2857, -111.4012),
        ("Mammoth Mountain", "mammoth-mountain", 37.6308, -119.0326), ("Palisades Tahoe", "palisades-tahoe", 39.1968, -120.2354),
    ]

    @MainActor static func fill() async {
        guard SkiDayStore.all().isEmpty else { return }
        UserDefaults.standard.set(false, forKey: CrewDays.shareKey)
        let samples = DemoDay.make(laps: 11)
        let result = Segmenter.segment(samples)
        let s = DayStats(result, samples: samples)
        let map = await ResortTrailMap.load("alta")
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        let base = SkiDay(id: UUID(), sport: .ski, start: .now, end: .now, resort: "Alta", resortSlug: "alta",
                          runs: TrackRecorder.namedRuns(result, samples, map: map), lifts: s.lifts, verticalM: s.vertical,
                          topSpeedMS: s.topSpeed, skiDistanceM: s.skiDistance, timeOnRunsS: s.timeOnRuns, timeOnLiftsS: s.timeOnLifts,
                          timeInLinesS: s.timeInLines, route: stride(from: 0, to: samples.count, by: 10).map { [samples[$0].lat, samples[$0].lng] },
                          paths: TrackRecorder.paths(result, samples), movedM: TrackRecorder.moved(samples, result), peakElevationM: TrackRecorder.peak(samples),
                          timeline: result.segments.map { .init(kind: $0.kind.rawValue, start: Date(timeIntervalSince1970: $0.startTime), end: Date(timeIntervalSince1970: $0.endTime)) })
        // (days ago, resort index, vertical scale, top speed m/s)
        let plan: [(Int, Int, Double, Double)] = [
            (0, 0, 1.0, s.topSpeed), (2, 1, 1.12, 19.2), (6, 0, 0.84, 17.1), (9, 2, 0.71, 15.6), (13, 3, 0.9, 16.4), (15, 1, 1.05, 18.8),
            (255, 4, 1.24, 20.1), (256, 4, 1.18, 19.4), (268, 0, 1.08, 18.2), (275, 1, 0.95, 17.7), (290, 5, 1.15, 19.9),
            (291, 5, 0.99, 18.5), (305, 2, 0.76, 15.9), (320, 6, 1.02, 18.0), (321, 6, 0.93, 17.2), (340, 7, 1.1, 19.0),
            (355, 0, 0.88, 16.8), (362, 3, 0.8, 16.1),
        ]
        // The replay is fast; stretch its clock so the day reads like a real one (about 4 hours from 9 AM).
        let t0 = samples.first?.time ?? Date.now.timeIntervalSince1970
        for (ago, r, k, top) in plan {
            let (name, slug, lat, lng) = resorts[r]
            let shift = { (p: [Double]) -> [Double] in [p[0] - 40.5765 + lat, p[1] + 111.6352 + lng] }
            let startAt = cal.date(byAdding: .day, value: -ago, to: today)!.addingTimeInterval(9 * 3600 + Double(ago % 4) * 1200)
            let time = { (d: Date) -> Date in startAt.addingTimeInterval((d.timeIntervalSince1970 - t0) * 3.6) }
            let runs = base.runs.map { SkiDay.Run(start: time($0.start), end: time($0.end), verticalM: $0.verticalM * k, topSpeedMS: $0.topSpeedMS,
                                                 distanceM: $0.distanceM * k, name: r == 0 ? $0.name : nil, difficulty: r == 0 ? $0.difficulty : nil,
                                                 lift: r == 0 ? $0.lift : nil) }
            let timeline = base.timeline?.map { SkiDay.Block(kind: $0.kind, start: time($0.start), end: time($0.end)) }
            var day = SkiDay(id: UUID(), sport: .ski, start: startAt, end: timeline?.last?.end ?? startAt.addingTimeInterval(4 * 3600),
                         resort: name, resortSlug: slug, runs: runs,
                         lifts: base.lifts, verticalM: base.verticalM * k, topSpeedMS: top, skiDistanceM: base.skiDistanceM * k,
                         timeOnRunsS: base.timeOnRunsS * 3.6, timeOnLiftsS: base.timeOnLiftsS * 3.6, timeInLinesS: base.timeInLinesS * 3.6,
                         route: base.route.map(shift), paths: base.paths?.map { SkiPath(kind: $0.kind, points: $0.points.map(shift)) },
                         movedM: (base.movedM ?? 0) * k, peakElevationM: base.peakElevationM, timeline: timeline)
            day.sharedWithCrews = true
            day.savedToHealth = true
            if ago == 0 { day.rodeWith = ["Sam", "Maya"] }
            SkiDayStore.save(day)
        }
    }
}
#endif

// A resort's lifts and trails from OpenStreetMap (snowway.app/api/app/resorts/<slug>/map), kept on the phone so
// the map and run names work with no signal on the mountain.
struct ResortTrailMap: Codable {
    struct Line: Codable {
        let name: String?
        let type: String?        // lifts: chair_lift, gondola, t-bar...
        let difficulty: String?  // runs
        let points: [[Double]]   // [lat, lng]
        var coordinates: [CLLocationCoordinate2D] { points.map { CLLocationCoordinate2D(latitude: $0[0], longitude: $0[1]) } }
    }
    let lifts: [Line]
    let runs: [Line]

    var trailLines: [TrailLine] { runs.map { TrailLine(name: $0.name, detail: $0.difficulty, points: $0.points.map { ($0[0], $0[1]) }) } }
    var liftLines: [TrailLine] { lifts.map { TrailLine(name: $0.name, detail: $0.type, points: $0.points.map { ($0[0], $0[1]) }) } }

    private static func file(_ slug: String) -> URL {
        let dir = SkiDayStore.folder.appendingPathComponent("ResortMaps", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("\(slug).json")
    }

    static func cached(_ slug: String) -> ResortTrailMap? {
        guard let data = try? Data(contentsOf: file(slug)) else { return nil }
        return try? JSONDecoder().decode(ResortTrailMap.self, from: data)
    }

    // The copy on the phone if it's under a week old, else a fresh one (falling back to the old copy offline).
    static func load(_ slug: String) async -> ResortTrailMap? {
        let url = file(slug)
        let age = (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate).map { Date.now.timeIntervalSince($0) }
        if let age, age < 7 * 86_400, let map = cached(slug) { return map }
        var parts = URLComponents(url: NativeAPI.base, resolvingAgainstBaseURL: false)!
        parts.path = "/api/app/resorts/\(slug)/map"
        guard let data = try? await NativeAPI.fetch(URLRequest(url: parts.url!, timeoutInterval: 20)),
              let map = try? JSONDecoder().decode(ResortTrailMap.self, from: data) else { return cached(slug) }
        try? data.write(to: url, options: .atomic)
        return map
    }
}

// Shares a day's totals with your crews (resort, date, times, vertical, runs, top speed: never the route) and gets
// back who you rode with. Sent again when the day is opened, so friends who save their day later show up.
@MainActor
enum CrewDays {
    static let shareKey = "snowway.shareDaysWithCrews"
    static var sharing: Bool { UserDefaults.standard.object(forKey: shareKey) as? Bool ?? true }

    // nil when it couldn't reach any crew (no signal): the day stays unshared and is tried again later.
    static func share(_ day: SkiDay) async -> [String]? {
        guard sharing else { return nil }
        // A day from a friend's tag has the friend's numbers: it already counts in that one crew (the server copied
        // it there when you accepted) and never goes to your other crews.
        if day.taggedBy != nil { return day.rodeWith ?? [] }
        let tokens = await CrewsStore.tokens()
        guard !tokens.isEmpty else { return [] }
        let iso = ISO8601DateFormatter()
        let fields: [String: String] = [
            "day_id": day.id.uuidString, "started_at": iso.string(from: day.start), "ended_at": iso.string(from: day.end),
            "skied_on": NativeAPI.dayFormatter.string(from: day.start), "resort_slug": day.resortSlug ?? "", "sport": day.sport.rawValue,
            "vertical_m": String(Int(day.verticalM)), "runs": String(day.runCount), "top_speed_ms": String(format: "%.1f", day.topSpeedMS),
        ]
        var form = URLComponents()
        form.queryItems = fields.map { URLQueryItem(name: $0.key, value: $0.value) }
        let body = (form.percentEncodedQuery ?? "").replacingOccurrences(of: "+", with: "%2B").data(using: .utf8)
        var names: [String] = [], reached = false
        for token in tokens {
            var parts = URLComponents(url: NativeAPI.base, resolvingAgainstBaseURL: false)!
            parts.path = "/crew/\(token)/days"
            var request = URLRequest(url: parts.url!, timeoutInterval: 15)
            request.httpMethod = "POST"
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.setValue("1", forHTTPHeaderField: "X-SnowWay-Native")
            request.httpBody = body
            await CrewPageStore.addCrewCookies(to: &request)
            guard let data = try? await NativeAPI.fetch(request),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
            reached = true
            for n in json["rode_with"] as? [String] ?? [] where !names.contains(n) { names.append(n) }
        }
        if reached { Analytics.capture("ski_day_shared", ["crews": tokens.count, "rode_with": names.count]) }
        return reached ? names : nil
    }

    // Days from the last two weeks that never reached the crews (ended with no signal): try again.
    static func retryUnshared() async {
        guard sharing else { return }
        for var day in SkiDayStore.all() where day.sharedWithCrews != true && day.start > .now.addingTimeInterval(-14 * 86_400) {
            if let rode = await share(day) { day.rodeWith = rode; day.sharedWithCrews = true; SkiDayStore.save(day) }
        }
    }
}
