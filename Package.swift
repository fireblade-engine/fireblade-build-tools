// swift-tools-version: 6.2
import PackageDescription

// BEGIN BINARIES (written by the shared-actions manifest writer; empty on main, filled at release tags)
#if os(macOS)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Apple", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.4/FirebladeBuildTool_Apple.artifactbundle.zip", checksum: "cd51789e3a2a21d2f69aaca307531825cf191e3a330418f3891f551e79bea4f0"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Apple", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.4/FirebladeEditorSupportTool_Apple.artifactbundle.zip", checksum: "f0bd8b82fa895dbbf992a5fb0b8fac53d6a71ad46b4a2071a30a974a032fd18b"),
]
#elseif os(Linux)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Linux", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.4/FirebladeBuildTool_Linux.artifactbundle.zip", checksum: "92560cd7b0a90829edbf57e571e9dfba73bb90b4fee82f7c03b3915abc489ce5"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Linux", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.4/FirebladeEditorSupportTool_Linux.artifactbundle.zip", checksum: "ee23e65be60d47fb2f3e8ac75c2baf2a8d9228648fc18b209fa5be07d8d09cd0"),
]
#elseif os(Windows)
let binaries: [Target] = [
    .binaryTarget(name: "FirebladeBuildTool_Windows", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.4/FirebladeBuildTool_Windows.artifactbundle.zip", checksum: "0fe171776c73384e68d74f4b656330eac9510c749a79b0866c66bc6b16eec692"),
    .binaryTarget(name: "FirebladeEditorSupportTool_Windows", url: "https://github.com/fireblade-engine/fireblade-build-tools/releases/download/1.2.4/FirebladeEditorSupportTool_Windows.artifactbundle.zip", checksum: "e1b8a3fa17269f060b1809a1359f56bcbfc7c673c506c9fbde1ddb749a739ea7"),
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
