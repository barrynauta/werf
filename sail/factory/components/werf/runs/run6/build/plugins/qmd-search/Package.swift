// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "qmd-search",
    platforms: [.macOS("27.0")],
    dependencies: [.package(path: "../protocol"), .package(path: "../test-host")],
    targets: [
        .target(name: "QmdSearch", dependencies: [.product(name: "PluginKit", package: "protocol")], swiftSettings: [.swiftLanguageMode(.v6)]),
        .executableTarget(name: "qmd-search", dependencies: ["QmdSearch"], path: "Sources/program", swiftSettings: [.swiftLanguageMode(.v6)]),
        .testTarget(
            name: "QmdSearchTests", dependencies: ["QmdSearch", .product(name: "PluginTestHost", package: "test-host")], swiftSettings: [.swiftLanguageMode(.v6)]),
    ]
)
