// swift-tools-version: 6.2
import PackageDescription

// BEGIN BINARIES (written by the shared-actions manifest writer; empty on main, filled at release tags)
#if os(macOS)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeEditorSupportTool_Apple", url: "https://github.com/fireblade-engine/fireblade-editor-support-tool/releases/download/1.0.1/FirebladeEditorSupportTool_Apple.artifactbundle.zip", checksum: "ab67648c9ccf0142ede7c087990326154c77f55c4cec26e05315a1a8db991bbd"),
]
#elseif os(Linux)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeEditorSupportTool_Linux", url: "https://github.com/fireblade-engine/fireblade-editor-support-tool/releases/download/1.0.1/FirebladeEditorSupportTool_Linux.artifactbundle.zip", checksum: "a773783867dc39bbaead3183fdd3000ac69e44bb90c07db00a2ec5f178f145a1"),
]
#elseif os(Windows)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeEditorSupportTool_Windows", url: "https://github.com/fireblade-engine/fireblade-editor-support-tool/releases/download/1.0.1/FirebladeEditorSupportTool_Windows.artifactbundle.zip", checksum: "7ac1ad606e06508cc801f2c2230cde19f0f7425e892f4895630826dee063eca9"),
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
