// swift-tools-version: 6.2
import PackageDescription

// Starts a plugin as Werf does, without Werf.
let package = Package(
    name: "test-host",
    platforms: [.macOS("27.0")],
    products: [.library(name: "PluginTestHost", targets: ["PluginTestHost"]), .executable(name: "plugin-test-host", targets: ["plugin-test-host"])],
    dependencies: [.package(path: "../protocol")],
    targets: [
        .target(name: "PluginTestHost", dependencies: [.product(name: "PluginSchema", package: "protocol")], swiftSettings: [.swiftLanguageMode(.v6)]),
        .executableTarget(name: "plugin-test-host", dependencies: ["PluginTestHost"], swiftSettings: [.swiftLanguageMode(.v6)]),
        .testTarget(name: "PluginTestHostTests", dependencies: ["PluginTestHost"], swiftSettings: [.swiftLanguageMode(.v6)]),
    ]
)
