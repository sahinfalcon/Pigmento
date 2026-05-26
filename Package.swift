// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PigmentoKit",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "PigmentoKit", targets: ["PigmentoKit"]),
        .executable(name: "Pigmento", targets: ["Pigmento"]),
    ],
    targets: [
        .target(
            name: "PigmentoKit",
            path: "Sources/PigmentoKit"
        ),
        .executableTarget(
            name: "Pigmento",
            dependencies: ["PigmentoKit"],
            path: "Sources/Pigmento"
        ),
        .testTarget(
            name: "PigmentoKitTests",
            dependencies: ["PigmentoKit"],
            path: "Tests/PigmentoKitTests"
        ),
    ]
)
