// swift-tools-version: 6.2
import PackageDescription

// BEGIN BINARIES (written by the shared-actions manifest writer; empty on main, filled at release tags)
#if os(macOS)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeEditorSupportTool_Apple", url: "https://github.com/fireblade-engine/fireblade-editor-support-tool/releases/download/1.0.0/FirebladeEditorSupportTool_Apple.artifactbundle.zip", checksum: "8bf1e09e696362c7b01de5d8387159186999ed6489405278d980762de6cd700f"),
]
#elseif os(Linux)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeEditorSupportTool_Linux", url: "https://github.com/fireblade-engine/fireblade-editor-support-tool/releases/download/1.0.0/FirebladeEditorSupportTool_Linux.artifactbundle.zip", checksum: "c43fd0a4c90d8d34e88af689674f1a0027f4af04846f9635b451d799999ef22c"),
]
#elseif os(Windows)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeEditorSupportTool_Windows", url: "https://github.com/fireblade-engine/fireblade-editor-support-tool/releases/download/1.0.0/FirebladeEditorSupportTool_Windows.artifactbundle.zip", checksum: "d4f04d15c72b8f0dcf02f403e28a9545917cbdbdd1b38793123de1fc351ad58a"),
]
#else
let binaries: [Target] = []
#endif
// END BINARIES

/// The editor support description tool in a package of its own: the only package that compiles swift-syntax from source.
/// The engine downloads the tool as a precompiled artifact bundle from this repo's releases.
let package = Package(
    name: "FirebladeEditorSupportTool",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "FirebladeEditorSupportTool", targets: ["FirebladeEditorSupportTool"])
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "604.0.0"),
        .package(url: "https://github.com/apple/swift-argument-parser.git", exact: "1.8.2"),
        .package(url: "https://github.com/apple/swift-system.git", from: "1.4.0")
    ],
    targets: binaries + [
        // Runs at game build time, so it is an executable and not part of the engine library.
        .executableTarget(
            name: "FirebladeEditorSupportTool",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SystemPackage", package: "swift-system")
            ],
            path: "FirebladeEditorSupportTool"
        ),
        .testTarget(
            name: "FirebladeEditorSupportToolTests",
            dependencies: [
                "FirebladeEditorSupportTool",
                .product(name: "SystemPackage", package: "swift-system")
            ],
            path: "Tests/FirebladeEditorSupportToolTests"
        )
    ]
)
