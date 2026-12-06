import XCTest
@testable import TrackingKit

// Synthetic days with known answers: real-world noise (GPS jitter, barometer wiggle, speed spikes), lift lines,
// lunch, a fall mid-run, and a walk around the house (which must find no runs at all).
final class SegmenterTests: XCTestCase {

    // Builds a day one second at a time. Lat moves north as we "travel"; altitude follows the plan exactly, noise added.
    struct DayBuilder {
        var samples: [Sample] = []
        var t: TimeInterval = 1_765_000_000
        var lat = 40.58, lng = -111.64, alt = 2600.0
        var rng = SeededRNG(seed: 42)
        var baroBias = 0.0

        mutating func add(seconds: Int, verticalSpeed: Double, speed: Double, motion: Sample.Motion = .unknown,
                          spikeEvery: Int = 0) {
            for i in 0..<seconds {
                t += 1
                alt += verticalSpeed
                let horizontal = max(0, speed * speed - verticalSpeed * verticalSpeed).squareRoot()
                lat += horizontal / 111_000
                baroBias += rng.next(-0.002, 0.002) // weather drift
                var reported = speed + rng.next(-0.3, 0.3)
                if spikeEvery > 0 && i % spikeEvery == spikeEvery - 1 { reported = 80 } // a GPS glitch
                samples.append(Sample(time: t, lat: lat + rng.next(-0.00004, 0.00004), lng: lng, horizontalAccuracy: 6,
                                      gpsAltitude: alt + rng.next(-8, 8), speed: max(0, reported), speedAccuracy: 0.8,
                                      baroAltitude: alt - 2600 + baroBias + rng.next(-0.4, 0.4), motion: motion))
            }
        }
        mutating func lap(drop: Double, runSpeed: Double = 11, liftLine: Int = 180) {
            add(seconds: liftLine, verticalSpeed: 0, speed: 0.2, motion: .stationary)       // lift line
            add(seconds: Int(drop / 2.2), verticalSpeed: 2.2, speed: 4.5)                     // chair ride up
            add(seconds: 40, verticalSpeed: 0, speed: 0.5, motion: .walking)                  // off the chair, strap in
            add(seconds: Int(drop / 1.6), verticalSpeed: -1.6, speed: runSpeed, spikeEvery: 97) // the run down
        }
    }

    func testLapsAreCountedWithRightVertical() {
        var d = DayBuilder()
        for _ in 0..<6 { d.lap(drop: 420) }
        let r = Segmenter.segment(d.samples)
        let stats = DayStats(r, samples: d.samples)
        XCTAssertEqual(stats.runs, 6)
        XCTAssertEqual(stats.lifts, 6)
        XCTAssertEqual(stats.vertical, 6 * 420, accuracy: 6 * 420 * 0.03)
        XCTAssertEqual(stats.topSpeed, 11.3, accuracy: 0.6, "GPS spikes of 80 m/s are ignored")
        XCTAssertGreaterThan(stats.timeInLines, 5 * 150)
    }

    func testAFallMidRunDoesNotSplitIt() {
        var d = DayBuilder()
        d.add(seconds: 200, verticalSpeed: 2.2, speed: 4.5)  // up
        d.add(seconds: 120, verticalSpeed: -1.6, speed: 11)  // half the run
        d.add(seconds: 90, verticalSpeed: 0, speed: 0.1, motion: .stationary) // a fall, 90 seconds
        d.add(seconds: 120, verticalSpeed: -1.6, speed: 11)  // the rest
        let stats = DayStats(Segmenter.segment(d.samples), samples: d.samples)
        XCTAssertEqual(stats.runs, 1)
        XCTAssertEqual(stats.vertical, 384, accuracy: 15)
    }

    func testLunchSplitsTheDayButAddsNothing() {
        var d = DayBuilder()
        d.lap(drop: 400)
        d.add(seconds: 45 * 60, verticalSpeed: 0, speed: 0.3, motion: .walking) // lunch
        d.lap(drop: 400)
        let stats = DayStats(Segmenter.segment(d.samples), samples: d.samples)
        XCTAssertEqual(stats.runs, 2)
        XCTAssertEqual(stats.vertical, 800, accuracy: 24)
    }

    func testSmallBumpsAreNotRuns() {
        var d = DayBuilder()
        d.add(seconds: 60, verticalSpeed: 0, speed: 1.2, motion: .walking)
        d.add(seconds: 12, verticalSpeed: -1.0, speed: 3) // 12 m dip, too small
        d.add(seconds: 60, verticalSpeed: 0, speed: 1.2, motion: .walking)
        let stats = DayStats(Segmenter.segment(d.samples), samples: d.samples)
        XCTAssertEqual(stats.runs, 0)
        XCTAssertEqual(stats.vertical, 0)
    }

    // Justin's test: walk around the house. The recorder runs, nothing breaks, and it finds no runs.
    func testAWalkAroundTheHouseFindsNoRuns() {
        var d = DayBuilder()
        d.add(seconds: 30 * 60, verticalSpeed: 0, speed: 1.3, motion: .walking)
        let r = Segmenter.segment(d.samples)
        let stats = DayStats(r, samples: d.samples)
        XCTAssertEqual(stats.runs, 0)
        XCTAssertEqual(stats.lifts, 0)
        XCTAssertEqual(stats.dayLength, 30 * 60 - 1, accuracy: 1)
    }

    func testTheDriveHomeIsNotARun() {
        var d = DayBuilder()
        d.lap(drop: 400)
        d.add(seconds: 600, verticalSpeed: -0.9, speed: 26, motion: .automotive) // down the canyon road
        let stats = DayStats(Segmenter.segment(d.samples), samples: d.samples)
        XCTAssertEqual(stats.runs, 1)
        XCTAssertEqual(stats.vertical, 400, accuracy: 12)
    }

    func testWithoutABarometerGpsAltitudeStillWorks() {
        var d = DayBuilder()
        for _ in 0..<3 { d.lap(drop: 450) }
        let noBaro = d.samples.map { s -> Sample in var s = s; s.baroAltitude = .nan; return s }
        let stats = DayStats(Segmenter.segment(noBaro), samples: noBaro)
        XCTAssertEqual(stats.runs, 3)
        XCTAssertEqual(stats.vertical, 1350, accuracy: 1350 * 0.08) // GPS altitude is rougher
    }

    func testRawLogRoundTripsExactly() throws {
        var d = DayBuilder()
        d.lap(drop: 300)
        let data = RawLog.encode(d.samples)
        XCTAssertEqual(try RawLog.decode(data), d.samples.map { s -> Sample in s })
        // A torn last record (the battery died mid-write) is dropped, not a crash.
        XCTAssertEqual(try RawLog.decode(data.dropLast(10)).count, d.samples.count - 1)
    }
}

// Repeatable noise for tests.
struct SeededRNG {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next(_ lo: Double, _ hi: Double) -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return lo + (hi - lo) * Double(state >> 11) / Double(1 << 53)
    }
}
