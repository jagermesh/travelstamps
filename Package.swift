// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RoampassCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "RoampassCore", targets: ["RoampassCore"])],
    targets: [
        .target(name: "RoampassCore", path: "Roampass/Core"),
        .testTarget(name: "RoampassCoreTests", dependencies: ["RoampassCore"], path: "Tests/RoampassCoreTests")
    ]
)
