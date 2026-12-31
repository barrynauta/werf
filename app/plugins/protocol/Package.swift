// swift-tools-version: 6.2
import PackageDescription

// What the plugins of this repository share: the server side of the protocol. It has no dependency, and
// Werf does not use it.
let package = Package(
    name: "protocol",
    platforms: [.macOS("26.0")],
    products: [.library(name: "PluginKit", targets: ["PluginKit"]), .library(name: "PluginSchema", targets: ["PluginSchema"])],
    targets: [
        .target(name: "PluginKit", swiftSettings: [.swiftLanguageMode(.v6)]),
        // Checks JSON against `schemas/`. The tests of PluginBook use the same file and the same schemas.
        .target(name: "PluginSchema", swiftSettings: [.swiftLanguageMode(.v6)]),
        .testTarget(name: "PluginKitTests", dependencies: ["PluginKit", "PluginSchema"], swiftSettings: [.swiftLanguageMode(.v6)]),
    ]
)
