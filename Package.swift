// swift-tools-version: 6.2
import PackageDescription

// BEGIN BINARIES (written by the shared-actions manifest writer; empty on main, filled at release tags)
#if os(macOS)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Apple", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.3/FirebladeBuildTool_Apple.artifactbundle.zip", checksum: "dfd042426e763c7eba982feb12da0050cb59f94306dfd188246865f722f4e511"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Apple", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.3/FirebladeEditorSupportTool_Apple.artifactbundle.zip", checksum: "5a204adcd3eae50746fbe1fce12812f0d9f8a5bf70fda5c1fb387ef29b095bcc"),
]
#elseif os(Linux)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Linux", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.3/FirebladeBuildTool_Linux.artifactbundle.zip", checksum: "de8df4dd23f4fe7ba1c50c36cd76f99b3a3ed622f64d7468b6924808eac441a5"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Linux", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.3/FirebladeEditorSupportTool_Linux.artifactbundle.zip", checksum: "fccefac7f20b3d30f61b77a3b2e0ab1f1d9f0ef67f66e94d50503a53ce5c9f3e"),
]
#elseif os(Windows)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Windows", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.3/FirebladeBuildTool_Windows.artifactbundle.zip", checksum: "6b47f35c30f7e5c9eadecbb770015a62159d1501938400d2aa9117b3a387b91b"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Windows", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.3/FirebladeEditorSupportTool_Windows.artifactbundle.zip", checksum: "2cff68a4074ec066b8a9a40d9f8b14a7edfc3ce00f0b5020362088143dd156cc"),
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
