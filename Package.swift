// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Burnrate",
    platforms: [.macOS(.v14)],
    dependencies: [
        // Zed stores its agent threads zstd-compressed; macOS has no system zstd.
        .package(url: "https://github.com/facebook/zstd.git", exact: "1.6.0"),
    ],
    targets: [
        .executableTarget(
            name: "Burnrate",
            dependencies: [.product(name: "libzstd", package: "zstd")],
            path: "Sources/Burnrate",
            linkerSettings: [.linkedLibrary("sqlite3")]
        )
    ]
)
