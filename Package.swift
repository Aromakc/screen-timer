// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "ScreenTimer",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .executable(name: "ScreenTimer", targets: ["ScreenTimer"])
    ],
    targets: [
        .executableTarget(
            name: "ScreenTimer",
            path: "Sources",
            resources: [
                .process("Resources")
            ]
        )
    ]
)
