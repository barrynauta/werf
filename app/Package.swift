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

let link: [Target.Dependency] = ["WerfCore", "WerfSystem", .product(name: "MCP", package: "swift-sdk")]
let parts: [Target.Dependency] = [
    "WerfCore", "WerfSystem", .product(name: "SwiftTermView", package: "SwiftTermView"),
    .product(name: "Markdown", package: "swift-markdown"), .product(name: "HighlightSwift", package: "HighlightSwift"),
]

let package = Package(
    name: "Werf",
    platforms: [.macOS("26.0")],
    products: [
        .library(name: "WerfCore", targets: ["WerfCore"]),
        .library(name: "WerfSystem", targets: ["WerfSystem"]),
        .executable(name: "werfcore-test", targets: ["werfcore-test"]),
        .executable(name: "WerfLink", targets: ["WerfLink"]),
        .executable(name: "WerfLinkTest", targets: ["WerfLinkTest"]),
        .executable(name: "Werf", targets: ["Werf"]),
        .executable(name: "WerfTest", targets: ["WerfTest"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", exact: "1.8.2"),
        // The view of the terminal: SwiftTerm 1.21.0 without its Metal shader, for that needs a part of
        // Xcode that is not on every Mac. The second line keeps the original in `Package.resolved`, so
        // that a scan of the packages finds it, and `Tests/tools/check-vendor.sh` compares the two.
        .package(path: "Vendor/SwiftTermView"),
        .package(url: "https://github.com/migueldeicaza/SwiftTerm", exact: "1.21.0"),
        .package(url: "https://github.com/modelcontextprotocol/swift-sdk", exact: "1.0.0"),
        .package(url: "https://github.com/swiftlang/swift-markdown", exact: "0.9.0"),
        .package(url: "https://github.com/appstefan/HighlightSwift", exact: "1.2.0"),
        .package(url: "https://github.com/weichsel/ZIPFoundation", exact: "0.9.21"),
    ],
    targets: [
        .target(name: "WerfCore", swiftSettings: strict),
        .target(
            name: "WerfSystem",
            dependencies: [
                "WerfCore", .product(name: "ZIPFoundation", package: "ZIPFoundation"),
                .product(name: "MCP", package: "swift-sdk"),
            ],
            swiftSettings: strict),
        .executableTarget(
            name: "werfcore-test",
            dependencies: [
                "WerfCore", "WerfSystem",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ],
            swiftSettings: strict),
        // The helper in both apps: tools for Claude, its hooks, and the start of a program in a tab.
        .executableTarget(name: "WerfLink", dependencies: link, swiftSettings: strict),
        .executableTarget(name: "WerfLinkTest", dependencies: link, swiftSettings: strict + [.define("WERF_TEST")]),
        // stack.sh puts the texts and pictures in the bundles.
        .executableTarget(
            name: "Werf", dependencies: parts, exclude: appResources, swiftSettings: app),
        .executableTarget(
            name: "WerfTest", dependencies: parts, exclude: appResources,
            swiftSettings: app + [.define("WERF_TEST")]),
        // Drives the test app for the smoke test; no part of any product.
        .executableTarget(name: "werf-drive", path: "Tests/drive", swiftSettings: [.swiftLanguageMode(.v5)]),
        // The test app with the driver inside, for a Mac whose screen is locked or in use. It has links to
        // the source of the app and is no part of any product either.
        .executableTarget(
            name: "werf-stage", dependencies: parts, path: "Tests/stage",
            swiftSettings: app + [.define("WERF_TEST")]),
        // The made-up plugin of the tests (ARCHITECTURE 5.9); no part of any product.
        .executableTarget(name: "made-up-plugin", path: "Tests/plugin", swiftSettings: [.swiftLanguageMode(.v5)]),
        .testTarget(name: "WerfCoreTests", dependencies: ["WerfCore"], swiftSettings: strict),
        .testTarget(
            name: "WerfSystemTests",
            dependencies: ["WerfCore", "WerfSystem", "werfcore-test", "WerfLinkTest", "made-up-plugin"], swiftSettings: strict),
        // The model of the app without its window, so these need no open screen.
        .testTarget(
            name: "WerfAppTests", dependencies: ["WerfCore", "WerfSystem", "WerfTest"], swiftSettings: app),
    ]
)
