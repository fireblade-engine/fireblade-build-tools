// swift-tools-version: 6.2
import PackageDescription

/// The editor support description tool in a package of its own: the only package that compiles swift-syntax from source.
/// The engine consumes the tool as a precompiled artifact bundle (`build-artifact-bundle.sh`).
let package = Package(
    name: "FirebladeEditorSupportTool",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "FirebladeEditorSupportTool", targets: ["FirebladeEditorSupportTool"])
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "604.0.0"),
        .package(url: "https://github.com/apple/swift-argument-parser.git", exact: "1.8.2")
    ],
    targets: [
        // Runs at game build time, so it is an executable and not part of the engine library.
        .executableTarget(
            name: "FirebladeEditorSupportTool",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax")
            ],
            path: "FirebladeEditorSupportTool"
        ),
        .testTarget(
            name: "FirebladeEditorSupportToolTests",
            dependencies: ["FirebladeEditorSupportTool"],
            path: "Tests/FirebladeEditorSupportToolTests"
        )
    ]
)
