// swift-tools-version: 6.2
import PackageDescription

let strict: [SwiftSetting] = [
    .swiftLanguageMode(.v6),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
]

// The app and its test build have the same source: `Sources/WerfTest` is a link to `Sources/Werf`.
// Only the test build has the flag, so nothing of ARCHITECTURE 5.9 gets into the release app.
let app: [SwiftSetting] = strict + [.defaultIsolation(MainActor.self)]
let appResources = ["Resources"]

let package = Package(
    name: "Werf",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "WerfCore", targets: ["WerfCore"]),
        .library(name: "WerfSystem", targets: ["WerfSystem"]),
        .executable(name: "werfcore-test", targets: ["werfcore-test"]),
        .executable(name: "Werf", targets: ["Werf"]),
        .executable(name: "WerfTest", targets: ["WerfTest"]),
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
        // stack.sh puts the texts and pictures in the bundles.
        .executableTarget(
            name: "Werf", dependencies: ["WerfCore", "WerfSystem"], exclude: appResources, swiftSettings: app),
        .executableTarget(
            name: "WerfTest", dependencies: ["WerfCore", "WerfSystem"], exclude: appResources,
            swiftSettings: app + [.define("WERF_TEST")]),
        // Drives the test app for the smoke test; no part of any product.
        .executableTarget(name: "werf-drive", path: "Tests/drive", swiftSettings: [.swiftLanguageMode(.v5)]),
        // The test app with the driver inside, for a Mac whose screen is locked or in use. It has links to
        // the source of the app and is no part of any product either.
        .executableTarget(
            name: "werf-stage", dependencies: ["WerfCore", "WerfSystem"], path: "Tests/stage",
            swiftSettings: app + [.define("WERF_TEST")]),
        .testTarget(name: "WerfCoreTests", dependencies: ["WerfCore"], swiftSettings: strict),
        .testTarget(
            name: "WerfSystemTests",
            dependencies: ["WerfCore", "WerfSystem", "werfcore-test"], swiftSettings: strict),
        // The model of the app without its window, so these need no open screen.
        .testTarget(
            name: "WerfAppTests", dependencies: ["WerfCore", "WerfSystem", "WerfTest"], swiftSettings: app),
    ]
)
