// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "JellyChartKit",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    products: [
        .library(
            name: "JellyChartKit",
            targets: ["JellyChartKit"]
        )
    ],
    targets: [
        .target(
            name: "JellyChartKit",
            path: "Sources/JellyChartKit"
        ),
        .testTarget(
            name: "JellyChartKitTests",
            dependencies: ["JellyChartKit"],
            path: "Tests/JellyChartKitTests",
            resources: [
                .copy("Fixtures")
            ]
        )
    ]
)
