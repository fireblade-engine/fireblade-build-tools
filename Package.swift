// swift-tools-version: 6.2
import PackageDescription

// BEGIN BINARIES (written by the shared-actions manifest writer; empty on main, filled at release tags)
#if os(macOS)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Apple", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.2/FirebladeBuildTool_Apple.artifactbundle.zip", checksum: "dc825fc6ab3d95fdae703b4cff3f022dddb754aa6cfb90faed0d29fdc59e9c26"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Apple", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.2/FirebladeEditorSupportTool_Apple.artifactbundle.zip", checksum: "8c50d9cdbf00a55f796f9bde52c6e54eb6bffdec099fe54a68aba2180e3f34b9"),
]
#elseif os(Linux)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Linux", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.2/FirebladeBuildTool_Linux.artifactbundle.zip", checksum: "cc8ba6cf97a03c5874012a55fea11095d361378d0a178fb8b90d32e781757914"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Linux", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.2/FirebladeEditorSupportTool_Linux.artifactbundle.zip", checksum: "51519c5a87b753bb80c752a0f2fde7f65ca04d9fd12a35f735c9054071f2c12c"),
]
#elseif os(Windows)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Windows", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.2/FirebladeBuildTool_Windows.artifactbundle.zip", checksum: "37c72f133095908506e280192df4a49141115949b2b45b2e71304f5eda74417f"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Windows", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.2/FirebladeEditorSupportTool_Windows.artifactbundle.zip", checksum: "9c052e30b551655e442e54d6e783645e14e2f3219df49bd890cabaeacfd42740"),
]
#else
let binaries: [Target] = []
#endif
// END BINARIES

/// The build tools that read Swift sources, in a package of their own: the only package that compiles swift-syntax from
/// source. The engine downloads each tool as a precompiled artifact bundle from this repo's releases.
let package = Package(
    name: "FirebladeBuildTools",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "FirebladeBuildTool", targets: ["FirebladeBuildTool"]),
        .executable(name: "FirebladeEditorSupportTool", targets: ["FirebladeEditorSupportTool"])
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "604.0.0"),
        .package(url: "https://github.com/apple/swift-argument-parser.git", exact: "1.8.2"),
        .package(url: "https://github.com/apple/swift-system.git", from: "1.9.1")
    ],
    targets: binaries + [
        // Reading sources and reporting build errors, the same for every tool of this package.
        .target(
            name: "ToolSupport",
            dependencies: [.product(name: "SystemPackage", package: "swift-system")],
            path: "ToolSupport"
        ),
        // The tools run at build time, so they are executables and not part of the engine library.
        .executableTarget(
            name: "FirebladeBuildTool",
            dependencies: [
                "ToolSupport",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax")
            ],
            path: "FirebladeBuildTool"
        ),
        .executableTarget(
            name: "FirebladeEditorSupportTool",
            dependencies: [
                "ToolSupport",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SystemPackage", package: "swift-system")
            ],
            path: "FirebladeEditorSupportTool"
        ),
        .testTarget(
            name: "FirebladeBuildToolTests",
            dependencies: ["FirebladeBuildTool", "ToolSupport"],
            path: "Tests/FirebladeBuildToolTests",
            swiftSettings: [.treatAllWarnings(as: .error)]
        ),
        .testTarget(
            name: "FirebladeEditorSupportToolTests",
            dependencies: [
                "FirebladeEditorSupportTool",
                "ToolSupport",
                .product(name: "SystemPackage", package: "swift-system")
            ],
            path: "Tests/FirebladeEditorSupportToolTests",
            swiftSettings: [.treatAllWarnings(as: .error)]
        )
    ]
)
