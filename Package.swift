// swift-tools-version: 6.2
import PackageDescription

// BEGIN BINARIES (written by the shared-actions manifest writer; empty on main, filled at release tags)
#if os(macOS)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeEditorSupportTool_Apple", url: "https://github.com/fireblade-engine/fireblade-editor-support-tool/releases/download/1.0.2/FirebladeEditorSupportTool_Apple.artifactbundle.zip", checksum: "584eb1a941232315578b0e036d15b47be1d631de72af1c5f459624daa164f32d"),
]
#elseif os(Linux)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeEditorSupportTool_Linux", url: "https://github.com/fireblade-engine/fireblade-editor-support-tool/releases/download/1.0.2/FirebladeEditorSupportTool_Linux.artifactbundle.zip", checksum: "647ea93a9ac2af0074bf0945e5ce568fb1e67c032b7d6c3362eeceb26417c67d"),
]
#elseif os(Windows)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeEditorSupportTool_Windows", url: "https://github.com/fireblade-engine/fireblade-editor-support-tool/releases/download/1.0.2/FirebladeEditorSupportTool_Windows.artifactbundle.zip", checksum: "9c089ea1d829171c6db3d70a035bbe6007a90e819f34aa4cff5fdf003c75a9b3"),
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
