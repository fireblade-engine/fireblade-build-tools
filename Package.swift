// swift-tools-version: 6.2
import PackageDescription

// BEGIN BINARIES (written by the shared-actions manifest writer; empty on main, filled at release tags)
#if os(macOS)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Apple", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/2.0.0/FirebladeBuildTool_Apple.artifactbundle.zip", checksum: "6c2d47c82b7f55c183f57493822a22e2b8d0755b2aacdac19999304d125ae646"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Apple", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/2.0.0/FirebladeEditorSupportTool_Apple.artifactbundle.zip", checksum: "2b37d7039e925275a3ba6a793d80586aea9442aeb17a388753a3ce41f6729902"),
]
#elseif os(Linux)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Linux", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/2.0.0/FirebladeBuildTool_Linux.artifactbundle.zip", checksum: "fa25f73754d1c841583e1aa9a06a6b07d3a3dc43bc300aef54a4f8c01c0eeb9a"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Linux", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/2.0.0/FirebladeEditorSupportTool_Linux.artifactbundle.zip", checksum: "5539b895647e1171cfbf0bcbe4af57248dc6910583c675a364ff159f4765e8c8"),
]
#elseif os(Windows)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Windows", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/2.0.0/FirebladeBuildTool_Windows.artifactbundle.zip", checksum: "d15913b5d51e488f47aa8dd14c3a394fc9456ba06568696b2a6391eb7c2e616c"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Windows", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/2.0.0/FirebladeEditorSupportTool_Windows.artifactbundle.zip", checksum: "42b6b1eeac23f30853320d412ce43a8b0248efc02873ccf765629416838f8022"),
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
