// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SelfieCore",
    platforms: [
        .iOS(.v16),
        // macOS is listed so `swift test` can run on a macOS host (CI).
        .macOS(.v13),
    ],
    products: [
        .library(name: "SelfieCore", targets: ["SelfieCore"]),
    ],
    targets: [
        .target(name: "SelfieCore"),
        .testTarget(name: "SelfieCoreTests", dependencies: ["SelfieCore"]),
    ]
)
