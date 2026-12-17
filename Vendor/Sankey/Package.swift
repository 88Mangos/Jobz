// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Sankey",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "Sankey", targets: ["Sankey"])],
    targets: [
        .target(name: "Sankey", swiftSettings: swiftSettings),
        .testTarget(
            name: "SankeyTests",
            dependencies: ["Sankey"],
            swiftSettings: swiftSettings
        )
    ],
    swiftLanguageModes: [.v6]
)

let swiftSettings: [SwiftSetting] = [
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("InternalImportsByDefault"),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
]
