// swift-tools-version: 5.9
// The tracker's logic with no UI: samples, the raw log, filters, run and lift detection, and the day's stats.
// Tested on a Mac with `swift test`; linked into the iPhone app and the Watch app.
import PackageDescription

let package = Package(
    name: "TrackingKit",
    platforms: [.iOS(.v17), .watchOS(.v10), .macOS(.v14)],
    products: [.library(name: "TrackingKit", targets: ["TrackingKit"])],
    targets: [
        .target(name: "TrackingKit"),
        .testTarget(name: "TrackingKitTests", dependencies: ["TrackingKit"]),
    ]
)
