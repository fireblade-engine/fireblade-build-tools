// swift-tools-version: 6.2
import PackageDescription

// BEGIN BINARIES (written by the shared-actions manifest writer; empty on main, filled at release tags)
#if os(macOS)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeEditorSupportTool_Apple", url: "https://github.com/fireblade-engine/fireblade-editor-support-tool/releases/download/1.0.4/FirebladeEditorSupportTool_Apple.artifactbundle.zip", checksum: "33142a139c7f028aea7b61b26ad8a318bca85c0abb72dca536bb389556b26c06"),
]
#elseif os(Linux)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeEditorSupportTool_Linux", url: "https://github.com/fireblade-engine/fireblade-editor-support-tool/releases/download/1.0.4/FirebladeEditorSupportTool_Linux.artifactbundle.zip", checksum: "5d07df8d6c047a13758ba94b647fd77d23d5d4713ba5d117e97d2cc1b1ab8d24"),
]
#elseif os(Windows)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeEditorSupportTool_Windows", url: "https://github.com/fireblade-engine/fireblade-editor-support-tool/releases/download/1.0.4/FirebladeEditorSupportTool_Windows.artifactbundle.zip", checksum: "66b358912aa6029ad8e7d1e1e060ce37b2b8e45561a0b7c25a2730325bb60af3"),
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
        .package(url: "https://github.com/apple/swift-system.git", from: "1.9.1")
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
