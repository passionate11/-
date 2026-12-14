// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "EyeRest",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "EyeRestCore", targets: ["EyeRestCore"]),
        .executable(name: "EyeRest", targets: ["EyeRest"])
    ],
    targets: [
        .target(
            name: "EyeRestCore",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI")
            ]
        ),
        .executableTarget(
            name: "EyeRest",
            dependencies: ["EyeRestCore"],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("EventKit"),
                .linkedFramework("UserNotifications"),
                .linkedFramework("ServiceManagement"),
                .linkedFramework("CoreGraphics")
            ]
        ),
        .testTarget(
            name: "EyeRestCoreTests",
            dependencies: ["EyeRestCore"]
        )
    ]
)
