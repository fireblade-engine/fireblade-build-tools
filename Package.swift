// swift-tools-version: 6.2
import PackageDescription

// BEGIN BINARIES (written by the shared-actions manifest writer; empty on main, filled at release tags)
#if os(macOS)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Apple", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.1/FirebladeBuildTool_Apple.artifactbundle.zip", checksum: "9bac31c1cd0e311110ad2626fb06dc2fb6910947c60907a6af47d26b3fd7a1b3"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Apple", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.1/FirebladeEditorSupportTool_Apple.artifactbundle.zip", checksum: "9d3a41e6e38ca57944e802366f43ea5b3e232cd4ec469e9d3c8ccaed630d5e93"),
]
#elseif os(Linux)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Linux", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.1/FirebladeBuildTool_Linux.artifactbundle.zip", checksum: "d87d1a495d5fcf69c95c596d7ef5a821db82cbf73ae4ee39cac72bf5ff1f9a42"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Linux", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.1/FirebladeEditorSupportTool_Linux.artifactbundle.zip", checksum: "fecbeacfbaf2e86d6ac919c157a9eae3550d72a024ae26ac428bc04c45831f3b"),
]
#elseif os(Windows)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Windows", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.1/FirebladeBuildTool_Windows.artifactbundle.zip", checksum: "b243d8daf3bbe80de2eef4ee899512b424b7e4995acbd07ea14aa8933d83a1f6"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Windows", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.1/FirebladeEditorSupportTool_Windows.artifactbundle.zip", checksum: "d7641ac8100396c47571f3588d30b9b0326e14bfc786aa210d4c4c9abe1f6958"),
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
            path: "Tests/FirebladeBuildToolTests"
        ),
        .testTarget(
            name: "FirebladeEditorSupportToolTests",
            dependencies: [
                "FirebladeEditorSupportTool",
                "ToolSupport",
                .product(name: "SystemPackage", package: "swift-system")
            ],
            path: "Tests/FirebladeEditorSupportToolTests"
        )
    ]
)
