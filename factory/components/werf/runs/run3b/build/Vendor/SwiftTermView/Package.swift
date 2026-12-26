// swift-tools-version: 6.0
import PackageDescription

// SwiftTerm 1.21.0 without its Metal shader, which needs Apple's separate Metal tools (ADR-002, 6.3).
// Everything else is the source of the release, unchanged; `Tests/tools/check-vendor.sh` compares it.
let package = Package(
    name: "SwiftTermView",
    platforms: [.macOS("27.0")],
    products: [.library(name: "SwiftTermView", targets: ["SwiftTermView"])],
    targets: [.target(name: "SwiftTermView", swiftSettings: [.swiftLanguageMode(.v5)])])
