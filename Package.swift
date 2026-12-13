// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TrailstampCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "TrailstampCore", targets: ["TrailstampCore"])],
    targets: [
        .target(name: "TrailstampCore", path: "Trailstamp/Core"),
        .testTarget(name: "TrailstampCoreTests", dependencies: ["TrailstampCore"], path: "Tests/TrailstampCoreTests")
    ]
)
