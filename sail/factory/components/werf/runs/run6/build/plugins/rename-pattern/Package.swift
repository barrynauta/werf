// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "rename-pattern",
    platforms: [.macOS("27.0")],
    dependencies: [.package(path: "../protocol"), .package(path: "../test-host")],
    targets: [
        .target(name: "RenamePattern", dependencies: [.product(name: "PluginKit", package: "protocol")], swiftSettings: [.swiftLanguageMode(.v6)]),
        .executableTarget(name: "rename-pattern", dependencies: ["RenamePattern"], path: "Sources/program", swiftSettings: [.swiftLanguageMode(.v6)]),
        .testTarget(
            name: "RenamePatternTests", dependencies: ["RenamePattern", .product(name: "PluginTestHost", package: "test-host")], swiftSettings: [.swiftLanguageMode(.v6)]),
    ]
)
