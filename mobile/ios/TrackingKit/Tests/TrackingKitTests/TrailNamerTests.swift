import XCTest
@testable import TrackingKit

final class TrailNamerTests: XCTestCase {
    // Two parallel trails 150 m apart running north, and a lift between them.
    let collins = TrailLine(name: "Collins", detail: "intermediate", points: [(40.580, -111.640), (40.590, -111.640)])
    let corkscrew = TrailLine(name: "Corkscrew", detail: "advanced", points: [(40.580, -111.6382), (40.590, -111.6382)])
    let unnamed = TrailLine(name: nil, detail: "easy", points: [(40.580, -111.6391), (40.590, -111.6391)])

    func line(lng: Double, jitter: Double = 0.00008) -> [(lat: Double, lng: Double)] {
        var out: [(lat: Double, lng: Double)] = []
        for i in 0..<40 {
            let lat: Double = 40.581 + Double(i) * 0.0002
            let wiggle: Double = i % 2 == 0 ? jitter : -jitter
            out.append((lat, lng + wiggle))
        }
        return out
    }

    func testARunIsNamedForTheTrailItFollows() {
        XCTAssertEqual(TrailNamer.name(line(lng: -111.64), among: [collins, corkscrew])?.name, "Collins")
        XCTAssertEqual(TrailNamer.name(line(lng: -111.6382), among: [collins, corkscrew]),
                       .init(name: "Corkscrew", detail: "advanced"))
    }

    func testMostOfTheRunWins() {
        let mixed = Array(line(lng: -111.64).prefix(30)) + Array(line(lng: -111.6382).suffix(10))
        XCTAssertEqual(TrailNamer.name(mixed, among: [collins, corkscrew])?.name, "Collins")
    }

    func testOffTheMapIsUnnamed() {
        XCTAssertNil(TrailNamer.name(line(lng: -111.60), among: [collins, corkscrew]), "3 km away matches nothing")
        XCTAssertNil(TrailNamer.name(line(lng: -111.6391), among: [unnamed]), "an unnamed trail can't name a run")
        XCTAssertNil(TrailNamer.name([], among: [collins]))
    }

    func testDistanceToALine() {
        XCTAssertEqual(TrailNamer.distance((40.585, -111.64), to: collins.points), 0, accuracy: 0.01)
        XCTAssertEqual(TrailNamer.distance((40.585, -111.6382), to: collins.points), 152, accuracy: 3)
        XCTAssertEqual(TrailNamer.distance((40.591, -111.64), to: collins.points), 110.5, accuracy: 1, "past the end: distance to the end point")
    }
}
