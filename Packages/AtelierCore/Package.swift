// swift-tools-version: 6.2

import PackageDescription

let swiftSettings: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility"),
]

let package = Package(
    name: "AtelierCore",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "AtelierCore", targets: ["AtelierCore"]),
    ],
    targets: [
        .target(
            name: "AtelierCore",
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "AtelierCoreTests",
            dependencies: ["AtelierCore"],
            resources: [.copy("Fixtures")],
            swiftSettings: swiftSettings
        ),
    ]
)
