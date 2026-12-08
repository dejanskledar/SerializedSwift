// swift-tools-version:6.0

import PackageDescription

let package = Package(
    name: "SerializedSwift",
    platforms: [
        .iOS(.v15),
        .macOS(.v12),
        .tvOS(.v15),
        .watchOS(.v8),
        .visionOS(.v1),
    ],
    products: [
        .library(name: "SerializedSwift", targets: ["SerializedSwift"]),
    ],
    targets: [
        .target(name: "SerializedSwift"),
        .testTarget(name: "SerializedSwiftTests", dependencies: ["SerializedSwift"]),
    ],
    swiftLanguageModes: [.v6]
)
