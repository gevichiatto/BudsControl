// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "BudsControl",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "BudsControl", targets: ["BudsControl"]),
        .library(name: "BudsProtocol", targets: ["BudsProtocol"]),
    ],
    targets: [
        // Pure, dependency-free implementation of the Galaxy Buds wire protocol.
        .target(name: "BudsProtocol"),

        // The menu bar app: Bluetooth transport, state and SwiftUI interface.
        .executableTarget(
            name: "BudsControl",
            dependencies: ["BudsProtocol"],
            linkerSettings: [
                .linkedFramework("IOBluetooth"),
                .linkedFramework("CoreBluetooth"),
            ]
        ),

        .testTarget(name: "BudsProtocolTests", dependencies: ["BudsProtocol"]),
    ]
)
