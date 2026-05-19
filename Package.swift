// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PigmentoKit",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "PigmentoKit", targets: ["PigmentoKit"]),
    ],
    targets: [
        .target(
            name: "PigmentoKit",
            path: "Sources/PigmentoKit"
        ),
        .testTarget(
            name: "PigmentoKitTests",
            dependencies: ["PigmentoKit"],
            path: "Tests/PigmentoKitTests"
        ),
    ]
)
