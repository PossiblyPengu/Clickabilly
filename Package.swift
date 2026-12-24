// swift-tools-version:5.9
// Only used to build and test the UI-free code with `swift test`, and to draw players without a Mac.
// To run the app, open RetroPlayer.xcodeproj.
import PackageDescription

let package = Package(
    name: "PlayerCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    targets: [
        .target(name: "PlayerCore", path: "RetroPlayer/Core"),
        .executableTarget(name: "Preview", dependencies: ["PlayerCore"], path: "scripts/preview", exclude: ["shoot.js"]),
        .testTarget(name: "PlayerCoreTests", dependencies: ["PlayerCore"], path: "Tests"),
    ]
)
