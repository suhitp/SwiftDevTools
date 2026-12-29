// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SwiftDevTools",
    platforms: [
        .iOS(.v16),
        .macOS(.v14)
    ],
    products: [
        .library(name: "SwiftDevTools", targets: ["SwiftDevTools"])
    ],
    dependencies: [
        .package(url: "https://github.com/krzysztofzablocki/Inject.git", from: "1.2.4"),
        .package(url: "https://github.com/kean/Pulse.git", from: "5.0.0")
    ],
    targets: [
        .target(
            name: "SwiftDevTools",
            dependencies: [
                "Inject",
                .product(name: "Pulse", package: "Pulse"),
                .product(name: "PulseUI", package: "Pulse")
            ]
        ),
        .testTarget(
            name: "SwiftDevToolsTests",
            dependencies: [
                "SwiftDevTools",
                .product(name: "Pulse", package: "Pulse")
            ]
        ),
        // Separate target: automatic mode swizzles URLSession for the whole process.
        .testTarget(
            name: "SwiftDevToolsAutomaticTests",
            dependencies: [
                "SwiftDevTools",
                .product(name: "Pulse", package: "Pulse")
            ]
        )
    ]
)
