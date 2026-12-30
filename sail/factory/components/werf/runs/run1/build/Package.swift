// swift-tools-version: 6.2
import PackageDescription

let strict: [SwiftSetting] = [
    .swiftLanguageMode(.v6),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
]

let package = Package(
    name: "Werf",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "WerfCore", targets: ["WerfCore"]),
        .library(name: "WerfSystem", targets: ["WerfSystem"]),
        .executable(name: "werfcore-test", targets: ["werfcore-test"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", exact: "1.8.2"),
    ],
    targets: [
        .target(name: "WerfCore", swiftSettings: strict),
        .target(name: "WerfSystem", dependencies: ["WerfCore"], swiftSettings: strict),
        .executableTarget(
            name: "werfcore-test",
            dependencies: [
                "WerfCore", "WerfSystem",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ],
            swiftSettings: strict),
        .testTarget(name: "WerfCoreTests", dependencies: ["WerfCore"], swiftSettings: strict),
        .testTarget(
            name: "WerfSystemTests",
            dependencies: ["WerfCore", "WerfSystem", "werfcore-test"], swiftSettings: strict),
    ]
)
