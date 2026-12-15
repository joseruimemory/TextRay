// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "TextRay",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "TextRayCore", targets: ["TextRayCore"]),
        .executable(name: "TextRayApp", targets: ["TextRayApp"]),
    ],
    targets: [
        .target(name: "TextRayCore"),
        .executableTarget(name: "TextRayApp", dependencies: ["TextRayCore"]),
        .testTarget(name: "TextRayCoreTests", dependencies: ["TextRayCore"]),
    ]
)
