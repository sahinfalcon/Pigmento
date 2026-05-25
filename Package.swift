// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PigmentoKit",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "PigmentoKit", targets: ["PigmentoKit"]),
        .executable(name: "PigmentoPreview", targets: ["PigmentoPreview"]),
    ],
    targets: [
        .target(
            name: "PigmentoKit",
            path: "Sources/PigmentoKit"
        ),
        .executableTarget(
            name: "PigmentoPreview",
            dependencies: ["PigmentoKit"],
            path: "Sources/PigmentoPreview"
        ),
        .testTarget(
            name: "PigmentoKitTests",
            dependencies: ["PigmentoKit"],
            path: "Tests/PigmentoKitTests"
        ),
    ]
)
