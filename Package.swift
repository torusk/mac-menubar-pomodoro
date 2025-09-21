// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MenuBarPomodoro",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .executable(
            name: "MenuBarPomodoro",
            targets: ["MenuBarPomodoro"]
        )
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "MenuBarPomodoro",
            resources: [
                .process("Resources")
            ]
        )
    ]
)
