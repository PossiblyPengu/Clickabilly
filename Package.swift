// swift-tools-version:5.9
// Only used to build and test the UI-free code with `swift test`.
// To run the app, open RetroPlayer.xcodeproj.
import PackageDescription

let package = Package(
    name: "PlayerCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    targets: [
        .target(name: "PlayerCore", path: "RetroPlayer/Core"),
        .testTarget(name: "PlayerCoreTests", dependencies: ["PlayerCore"], path: "Tests"),
    ]
)
