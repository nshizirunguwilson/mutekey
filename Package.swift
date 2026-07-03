// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MuteKey",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "MuteKeyCore"),
        .executableTarget(name: "MuteKeyApp", dependencies: ["MuteKeyCore"]),
        .testTarget(name: "MuteKeyCoreTests", dependencies: ["MuteKeyCore"]),
    ]
)
