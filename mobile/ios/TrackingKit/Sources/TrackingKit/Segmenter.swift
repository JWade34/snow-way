import Foundation

// Turns a day of samples into runs, lifts, lift lines and the rest. The same code runs live (on everything so far,
// every few seconds) and once more when the day ends, so the live screen and the saved day never disagree on method.
//
// How it decides, in order:
// 1. Altitude: the barometer when the phone has one (precise for changes), else GPS altitude; a 5-sample median
//    removes spikes.
// 2. Vertical speed: the altitude change over a 20-second window. Horizontal speed: Doppler when it's trustworthy,
//    else distance over time; a 3-sample median removes spikes.
// 3. Each second is labeled: going down while moving (run), going up steadily (lift), a car (transport), or neither.
// 4. Labels are smoothed: short blips join their neighbors, pauses under 3 minutes inside a run (a fall, waiting for
//    a friend) stay in the run, and pieces too small to be a real run or lift are dropped.
// 5. A still or shuffling stretch right before a lift becomes the lift line.
public enum Segmenter {
    public struct Tuning: Sendable {
        public var runDownSpeed = -0.3      // m/s vertical: below this while moving is skiing down
        public var runMinMove = 1.5         // m/s horizontal while on a run
        public var liftUpSpeed = 0.25       // m/s vertical: above this is riding up (surface lifts climb slowly)
        public var liftMaxSpeed = 9.0       // m/s horizontal: faster than any lift
        public var transportSpeed = 25.0    // m/s: a car on a road
        public var minRunDrop = 30.0        // meters: smaller descents aren't a run (100 ft)
        public var minRunTime = 30.0        // seconds
        public var minLiftClimb = 25.0      // meters
        public var minLiftTime = 60.0       // seconds
        public var maxPauseInRun = 180.0    // seconds: a stop this short inside a run doesn't split it
        public var verticalWindow = 20.0    // seconds for the vertical speed slope
        public var maxSpeed = 40.0          // m/s (89 mph): faster readings are GPS errors
        public init() {}
    }

    public enum Kind: String, Codable, Sendable { case run, lift, liftLine, idle, transport }

    public struct Segment: Equatable, Sendable {
        public var kind: Kind
        public var start: Int // sample index, inclusive
        public var end: Int   // sample index, inclusive
        public var startTime: TimeInterval
        public var endTime: TimeInterval
        public var vertical: Double  // meters descended (runs) or climbed (lifts), always positive
        public var distance: Double  // meters on the ground
        public var topSpeed: Double  // m/s
        public var duration: TimeInterval { endTime - startTime }
    }

    public struct Result: Sendable {
        public var segments: [Segment]
        public var altitude: [Double]   // filtered altitude per sample
        public var speed: [Double]      // filtered horizontal speed per sample
        public var runs: [Segment] { segments.filter { $0.kind == .run } }
        public var lifts: [Segment] { segments.filter { $0.kind == .lift } }
    }

    public static func segment(_ samples: [Sample], tuning t: Tuning = Tuning()) -> Result {
        let n = samples.count
        guard n > 2 else { return Result(segments: [], altitude: samples.map(\.gpsAltitude), speed: samples.map { max($0.speed, 0) }) }
        let alt = filteredAltitude(samples)
        let spd = filteredSpeed(samples, cap: t.maxSpeed)
        let vs = verticalSpeed(samples, alt, window: t.verticalWindow)

        // 3. Raw label per sample.
        var label = [Kind](repeating: .idle, count: n)
        for i in 0..<n {
            if samples[i].motion == .automotive || spd[i] > t.transportSpeed { label[i] = .transport }
            else if vs[i] < t.runDownSpeed && spd[i] > t.runMinMove { label[i] = .run }
            else if vs[i] > t.liftUpSpeed && spd[i] < t.liftMaxSpeed { label[i] = .lift }
        }

        // 4. Smooth: blips under 15 s take their surroundings' label.
        label = absorbBlips(label, samples, shorterThan: 15)
        var segs = makeSegments(label, samples, alt, spd)

        // Pauses inside a run (idle between two run pieces, short) stay in the run.
        segs = mergePauses(segs, kind: .run, maxGap: t.maxPauseInRun)
        segs = mergePauses(segs, kind: .lift, maxGap: 60) // a lift that stops for a minute is still one lift
        segs = recompute(segs, samples, alt, spd)

        // Too small to count: becomes idle, then neighbors merge again.
        segs = segs.map { s in
            var s = s
            if s.kind == .run && (s.vertical < t.minRunDrop || s.duration < t.minRunTime) { s.kind = .idle }
            if s.kind == .lift && (s.vertical < t.minLiftClimb || s.duration < t.minLiftTime) { s.kind = .idle }
            return s
        }
        segs = mergeSameKind(segs)
        segs = mergePauses(segs, kind: .run, maxGap: t.maxPauseInRun)
        segs = recompute(segs, samples, alt, spd)

        // 5. The idle stretch right before a lift, if it barely moved, is the lift line.
        // (How far it ended from where it began, not the path: GPS jitter adds meters every second while standing.)
        for i in segs.indices where segs[i].kind == .idle && i + 1 < segs.count && segs[i + 1].kind == .lift {
            let a = samples[segs[i].start], b = samples[segs[i].end]
            if groundDistance((a.lat, a.lng), (b.lat, b.lng)) < 150 && segs[i].duration < 30 * 60 { segs[i].kind = .liftLine }
        }
        return Result(segments: segs, altitude: alt, speed: spd)
    }

    // MARK: Filters

    static func filteredAltitude(_ samples: [Sample]) -> [Double] {
        let useBaro = samples.filter(\.hasBarometer).count > samples.count / 2
        let raw = samples.map { useBaro && $0.hasBarometer ? $0.baroAltitude : $0.gpsAltitude }
        return median(raw, radius: useBaro ? 2 : 4) // GPS altitude is noisier: a wider window
    }

    static func filteredSpeed(_ samples: [Sample], cap: Double) -> [Double] {
        var out = [Double](repeating: 0, count: samples.count)
        for i in samples.indices {
            let s = samples[i]
            if s.speed >= 0 && (s.speedAccuracy < 0 || s.speedAccuracy < 1.5) && s.hasGoodFix {
                out[i] = s.speed
            } else if i > 0 {
                let p = samples[i - 1]
                let dt = s.time - p.time
                out[i] = dt > 0 ? groundDistance((p.lat, p.lng), (s.lat, s.lng)) / dt : 0
            }
            if out[i] > cap { out[i] = i > 0 ? out[i - 1] : 0 } // a spike: keep the last good value
        }
        return median(out, radius: 1)
    }

    static func verticalSpeed(_ samples: [Sample], _ alt: [Double], window: Double) -> [Double] {
        var out = [Double](repeating: 0, count: samples.count)
        var lo = 0, hi = 0
        for i in samples.indices {
            while samples[i].time - samples[lo].time > window / 2 { lo += 1 }
            while hi + 1 < samples.count && samples[hi + 1].time - samples[i].time <= window / 2 { hi += 1 }
            let dt = samples[hi].time - samples[lo].time
            out[i] = dt > 0 ? (alt[hi] - alt[lo]) / dt : 0
        }
        return out
    }

    static func median(_ v: [Double], radius: Int) -> [Double] {
        guard radius > 0 else { return v }
        return v.indices.map { i in
            let w = v[max(0, i - radius)...min(v.count - 1, i + radius)].sorted()
            return w[w.count / 2]
        }
    }

    // MARK: Segments

    static func absorbBlips(_ label: [Kind], _ samples: [Sample], shorterThan: Double) -> [Kind] {
        var out = label
        var i = 0
        while i < out.count {
            var j = i
            while j + 1 < out.count && out[j + 1] == out[i] { j += 1 }
            let short = samples[j].time - samples[i].time < shorterThan
            if short {
                let before = i > 0 ? out[i - 1] : nil
                let after = j + 1 < out.count ? out[j + 1] : nil
                if let fill = before ?? after, before == nil || after == nil || before == after {
                    for k in i...j { out[k] = fill }
                }
            }
            i = j + 1
        }
        return out
    }

    static func makeSegments(_ label: [Kind], _ samples: [Sample], _ alt: [Double], _ spd: [Double]) -> [Segment] {
        var segs: [Segment] = []
        var i = 0
        while i < label.count {
            var j = i
            while j + 1 < label.count && label[j + 1] == label[i] { j += 1 }
            segs.append(Segment(kind: label[i], start: i, end: j, startTime: samples[i].time, endTime: samples[j].time,
                                vertical: 0, distance: 0, topSpeed: 0))
            i = j + 1
        }
        return recompute(segs, samples, alt, spd)
    }

    static func mergePauses(_ segs: [Segment], kind: Kind, maxGap: Double) -> [Segment] {
        var out: [Segment] = []
        for s in segs {
            if s.kind == kind, out.count >= 2, out[out.count - 1].kind == .idle, out[out.count - 2].kind == kind,
               out[out.count - 1].duration <= maxGap {
                out.removeLast()
                out[out.count - 1].end = s.end
                out[out.count - 1].endTime = s.endTime
            } else {
                out.append(s)
            }
        }
        return mergeSameKind(out)
    }

    static func mergeSameKind(_ segs: [Segment]) -> [Segment] {
        var out: [Segment] = []
        for s in segs {
            if let last = out.last, last.kind == s.kind {
                out[out.count - 1].end = s.end
                out[out.count - 1].endTime = s.endTime
            } else {
                out.append(s)
            }
        }
        return out
    }

    static func recompute(_ segs: [Segment], _ samples: [Sample], _ alt: [Double], _ spd: [Double]) -> [Segment] {
        segs.map { s in
            var s = s
            var down = 0.0, up = 0.0, dist = 0.0, top = 0.0
            if s.end > s.start {
                for k in (s.start + 1)...s.end {
                    let d = alt[k] - alt[k - 1]
                    if d < 0 { down -= d } else { up += d }
                    dist += groundDistance((samples[k - 1].lat, samples[k - 1].lng), (samples[k].lat, samples[k].lng))
                }
            }
            for k in s.start...s.end { top = max(top, spd[k]) }
            // Net change, so altitude noise inside a segment doesn't add up into fake vertical.
            let net = alt[s.end] - alt[s.start]
            s.vertical = s.kind == .lift ? max(net, 0) : s.kind == .run ? max(-net, 0) : min(down, up)
            s.distance = dist
            s.topSpeed = s.kind == .run ? top : 0
            return s
        }
    }
}

// The day's totals, as shown on the live screen and saved to Apple Health.
public struct DayStats: Equatable, Sendable {
    public var runs: Int
    public var lifts: Int
    public var vertical: Double        // meters descended on runs
    public var topSpeed: Double        // m/s, on runs
    public var skiDistance: Double     // meters on runs
    public var timeOnRuns: TimeInterval
    public var timeOnLifts: TimeInterval
    public var timeInLines: TimeInterval
    public var dayLength: TimeInterval

    public init(_ r: Segmenter.Result, samples: [Sample]) {
        let runs = r.runs, lifts = r.lifts
        self.runs = runs.count
        self.lifts = lifts.count
        vertical = runs.reduce(0) { $0 + $1.vertical }
        topSpeed = runs.map(\.topSpeed).max() ?? 0
        skiDistance = runs.reduce(0) { $0 + $1.distance }
        timeOnRuns = runs.reduce(0) { $0 + $1.duration }
        timeOnLifts = lifts.reduce(0) { $0 + $1.duration }
        timeInLines = r.segments.filter { $0.kind == .liftLine }.reduce(0) { $0 + $1.duration }
        dayLength = (samples.last?.time ?? 0) - (samples.first?.time ?? 0)
    }
}
