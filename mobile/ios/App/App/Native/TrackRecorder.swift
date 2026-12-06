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
    }

    static func delete(_ day: SkiDay) {
        let days = all().filter { $0.id != day.id }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(days) { try? data.write(to: file, options: .atomic) }
        try? FileManager.default.removeItem(at: rawLog(day.id))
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
        movedM = Self.moved(samples)
        let recent = samples.suffix(10).filter(\.hasGoodFix).map(\.gpsAltitude).sorted()
        if !recent.isEmpty { elevationM = recent[recent.count / 2] }
        SkiDayActivity.update(stats: stats, now: now, sport: sport, started: startedAt ?? .now)
    }

    // Distance moved: only steps of 15 m or more from the last counted point, so GPS drift while standing adds nothing.
    static func moved(_ samples: [Sample]) -> Double {
        var total = 0.0
        var anchor: Sample?
        for s in samples where s.hasGoodFix {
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
        let route = stride(from: 0, to: samples.count, by: 10).map { [samples[$0].lat, samples[$0].lng] }
        var day = SkiDay(id: dayID, sport: sport, start: startedAt ?? .now, end: .now, resort: resortName, resortSlug: resortSlug,
                         runs: result.runs.map { .init(start: Date(timeIntervalSince1970: $0.startTime), end: Date(timeIntervalSince1970: $0.endTime),
                                                       verticalM: $0.vertical, topSpeedMS: $0.topSpeed, distanceM: $0.distance) },
                         lifts: s.lifts, verticalM: s.vertical, topSpeedMS: s.topSpeed, skiDistanceM: s.skiDistance,
                         timeOnRunsS: s.timeOnRuns, timeOnLiftsS: s.timeOnLifts, timeInLinesS: s.timeInLines, route: route,
                         paths: Self.paths(result, samples), movedM: Self.moved(samples))
        SkiDayStore.save(day)
        Analytics.capture("ski_day_ended", ["sport": sport.rawValue, "runs": s.runs, "minutes": Int(s.dayLength / 60)])
        SkiDayActivity.end()
        if await SkiHealth.save(day, samples: samples) {
            day.savedToHealth = true
            SkiDayStore.save(day)
        }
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
                "app.snowway.runs": day.runs.count,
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
    static func make(laps: Int) -> [Sample] {
        var out: [Sample] = []
        var t = Date.now.timeIntervalSince1970, lat = 40.58, alt = 0.0
        func add(_ seconds: Int, _ vs: Double, _ speed: Double, _ m: Sample.Motion = .unknown) {
            for _ in 0..<seconds {
                t += 1; alt += vs; lat += max(0, speed * speed - vs * vs).squareRoot() / 111_000
                out.append(Sample(time: t, lat: lat + Double.random(in: -0.00003...0.00003), lng: -111.64, horizontalAccuracy: 6,
                                  gpsAltitude: 2600 + alt + Double.random(in: -6...6), speed: speed + Double.random(in: -0.3...0.3),
                                  speedAccuracy: 0.8, baroAltitude: alt + Double.random(in: -0.3...0.3), motion: m))
            }
        }
        for i in 0..<laps {
            add(150, 0, 0.2, .stationary)
            add(200, 2.2, 4.5)
            add(40, 0, 0.5, .walking)
            add(260 + i * 20, -1.7, 11 + Double(i))
        }
        return out
    }
}
#endif
