// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Paint",
    platforms: [.macOS(.v12)],
    products: [
        .library(name: "PaintCore", targets: ["PaintCore"]),
        .executable(name: "PaintApp", targets: ["PaintApp"])
    ],
    targets: [
        .target(
            name: "PaintCore",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("CoreGraphics")
            ]
        ),
        .executableTarget(
            name: "PaintApp",
            dependencies: ["PaintCore"],
            linkerSettings: [.linkedFramework("AppKit")]
        ),
        .testTarget(
            name: "PaintCoreTests",
            dependencies: ["PaintCore"]
        )
    ]
)
