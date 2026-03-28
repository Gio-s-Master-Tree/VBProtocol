// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "VBProtocol",
    platforms: [
        .macOS(.v26),
        .iOS(.v19)
    ],
    products: [
        .library(
            name: "VBProtocol",
            targets: ["VBProtocol"]
        )
    ],
    targets: [
        .target(
            name: "VBProtocol",
            path: "Sources/VBProtocol"
        ),
        .testTarget(
            name: "VBProtocolTests",
            dependencies: ["VBProtocol"],
            path: "Tests/VBProtocolTests"
        )
    ]
)
