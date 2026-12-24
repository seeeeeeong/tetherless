// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Tetherless",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "TetherlessCore"),
        .target(name: "TetherlessMenu", dependencies: ["TetherlessCore"]),
        .executableTarget(name: "Tetherless", dependencies: ["TetherlessMenu"]),
        .testTarget(name: "TetherlessCoreTests", dependencies: ["TetherlessCore"]),
        .testTarget(name: "TetherlessMenuTests", dependencies: ["TetherlessMenu"]),
    ]
)
