// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "RegimenCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "RegimenCore", targets: ["RegimenCore"])
    ],
    targets: [
        .target(
            name: "RegimenCore",
            path: "Sources/RegimenCore"
        ),
        .testTarget(
            name: "RegimenCoreTests",
            dependencies: ["RegimenCore"],
            path: "Tests/RegimenCoreTests"
        )
    ]
)
