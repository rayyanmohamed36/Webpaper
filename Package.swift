// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Webpaper",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "Webpaper", targets: ["Webpaper"])
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "Webpaper",
            path: "Sources",
            resources: [
                .process("Resources")
            ]
        )
    ]
)
