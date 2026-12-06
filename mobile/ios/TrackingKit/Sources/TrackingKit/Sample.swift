import Foundation

// One reading, about once a second: where the phone is, how fast, and the barometer's altitude.
// Live recording, replays and tests all feed the same samples through the same code.
public struct Sample: Equatable, Sendable {
    public var time: TimeInterval        // seconds since 1970
    public var lat: Double
    public var lng: Double
    public var horizontalAccuracy: Double // meters; negative means no fix
    public var gpsAltitude: Double        // meters above sea level (GPS)
    public var speed: Double              // m/s from Doppler; negative means unknown
    public var speedAccuracy: Double      // m/s; negative means unknown
    public var course: Double             // degrees; negative means unknown
    public var baroAltitude: Double       // meters, relative to the day's start (barometer); NaN when there is none
    public var motion: Motion

    public enum Motion: UInt8, Sendable { case unknown = 0, stationary, walking, running, automotive, cycling }

    public init(time: TimeInterval, lat: Double, lng: Double, horizontalAccuracy: Double = 5, gpsAltitude: Double,
                speed: Double = -1, speedAccuracy: Double = -1, course: Double = -1,
                baroAltitude: Double = .nan, motion: Motion = .unknown) {
        self.time = time; self.lat = lat; self.lng = lng; self.horizontalAccuracy = horizontalAccuracy
        self.gpsAltitude = gpsAltitude; self.speed = speed; self.speedAccuracy = speedAccuracy; self.course = course
        self.baroAltitude = baroAltitude; self.motion = motion
    }

    public var hasBarometer: Bool { !baroAltitude.isNaN }
    public var hasGoodFix: Bool { horizontalAccuracy >= 0 && horizontalAccuracy < 30 }
}

// Distance on the ground between two points (haversine), in meters.
public func groundDistance(_ a: (Double, Double), _ b: (Double, Double)) -> Double {
    let r = 6_371_000.0
    let dLat = (b.0 - a.0) * .pi / 180, dLng = (b.1 - a.1) * .pi / 180
    let h = sin(dLat / 2) * sin(dLat / 2) + cos(a.0 * .pi / 180) * cos(b.0 * .pi / 180) * sin(dLng / 2) * sin(dLng / 2)
    return 2 * r * asin(min(1, sqrt(h)))
}
