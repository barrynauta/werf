// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "note-facts",
    platforms: [.macOS("26.0")],
    dependencies: [.package(path: "../protocol"), .package(path: "../test-host")],
    targets: [
        .target(name: "NoteFacts", dependencies: [.product(name: "PluginKit", package: "protocol")], swiftSettings: [.swiftLanguageMode(.v6)]),
        .executableTarget(name: "note-facts", dependencies: ["NoteFacts"], path: "Sources/program", swiftSettings: [.swiftLanguageMode(.v6)]),
        .testTarget(
            name: "NoteFactsTests", dependencies: ["NoteFacts", .product(name: "PluginTestHost", package: "test-host")], swiftSettings: [.swiftLanguageMode(.v6)]),
    ]
)
