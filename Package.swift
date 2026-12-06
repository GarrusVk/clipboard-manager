// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "ClipboardManager",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "ClipCore"),
        .executableTarget(name: "ClipboardManager", dependencies: ["ClipCore"]),
        // Run with: swift run ClipCoreChecks
        .executableTarget(name: "ClipCoreChecks", dependencies: ["ClipCore"], path: "Tests/ClipCoreChecks"),
    ]
)
