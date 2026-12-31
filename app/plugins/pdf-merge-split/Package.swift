// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "pdf-merge-split",
    platforms: [.macOS("26.0")],
    dependencies: [.package(path: "../protocol"), .package(path: "../test-host")],
    targets: [
        .target(name: "PDFMergeSplit", dependencies: [.product(name: "PluginKit", package: "protocol")], swiftSettings: [.swiftLanguageMode(.v6)]),
        .executableTarget(name: "pdf-merge-split", dependencies: ["PDFMergeSplit"], path: "Sources/program", swiftSettings: [.swiftLanguageMode(.v6)]),
        .testTarget(
            name: "PDFMergeSplitTests", dependencies: ["PDFMergeSplit", .product(name: "PluginTestHost", package: "test-host")], swiftSettings: [.swiftLanguageMode(.v6)]),
    ]
)
