import Foundation
import Testing

@testable import FirebladeEditorSupportTool

@Suite struct AddEditorSupportCommandTests {
    /// A game manifest as `fireforge game new` wrote it before the editor support target existed.
    private static let manifest = """
    // swift-tools-version: 6.2.0
    import PackageDescription

    var engineSwiftFlags = ["-I", "products"]
    let engineLinkFlags = ["-L", "products", "-lFireblade"]

    let package = Package(
        name: "Demo",
        products: [
            .library(name: "Demo", type: .dynamic, targets: ["Demo"])
        ],
        dependencies: [
            .package(path: "Caches/FirebladeEngineProducts/FirebladeGamePlugin")
        ],
        targets: [
            .target(
                name: "Demo",
                swiftSettings: [.unsafeFlags(engineSwiftFlags)],
                linkerSettings: [.unsafeFlags(engineLinkFlags)],
                plugins: [
                    .plugin(name: "FirebladeGamePlugin", package: "FirebladeGamePlugin")
                ]
            ),
            .testTarget(
                name: "DemoTests",
                dependencies: ["Demo"]
            )
        ]
    )
    """

    @Test func insertsTargetProductAndPlugin() throws {
        let result = try EditorSupportManifest(source: Self.manifest, path: "Package.swift").addingEditorSupport(toGame: "Demo")

        #expect(result.contains(#".library(name: "DemoDevelopment", type: .dynamic, targets: ["Demo", "DemoEditorSupport"])"#))
        #expect(result.contains(#"name: "DemoEditorSupport""#))
        #expect(result.contains(Self.supportDependencies(imGuiPackage: "ImGui")))
        #expect(result.contains(#"linkerSettings: [.unsafeFlags(engineLinkFlags + ["-lFirebladeEditorSupport"])]"#))
        #expect(result.contains(#".plugin(name: "FirebladeEditorSupportPlugin", package: "FirebladeGamePlugin")"#))
        #expect(result.contains(#"name: "DemoTests""#))
    }

    private static let pluginDependency = #".package(path: "Caches/FirebladeEngineProducts/FirebladeGamePlugin")"#

    private static func supportDependencies(imGuiPackage: String) -> String {
        """
                    dependencies: [
                        "Demo",
                        .product(name: "ImGui", package: "\(imGuiPackage)")
                    ],
        """
    }

    @Test func listsTheImGuiPackageNextToThePluginPackage() throws {
        let result = try EditorSupportManifest(source: Self.manifest, path: "Package.swift").addingEditorSupport(toGame: "Demo")

        #expect(result.contains(Self.pluginDependency + ",\n        " + #".package(path: "Caches/FirebladeEngineProducts/ImGui")"# + "\n    ],"))
    }

    @Test func keepsAListedImGuiPackage() throws {
        let listed = Self.pluginDependency + ",\n        " + #".package(path: "Libraries/ImGui")"#
        let source = Self.manifest.replacingOccurrences(of: Self.pluginDependency, with: listed)

        let result = try EditorSupportManifest(source: source, path: "Package.swift").addingEditorSupport(toGame: "Demo")

        #expect(result.contains(listed + "\n    ],"))
        #expect(result.contains(Self.supportDependencies(imGuiPackage: "ImGui")))
    }

    @Test func takesImGuiFromThePackageTheGameTargetNames() throws {
        let source = Self.manifest
            .replacingOccurrences(of: Self.pluginDependency, with: Self.pluginDependency + #", .package(url: "https://example.com/swift-imgui.git", exact: "1.0.0")"#)
            .replacingOccurrences(of: #"name: "Demo",\#n            swiftSettings"#, with: #"name: "Demo",\#n            dependencies: [.product(name: "ImGui", package: "swift-imgui")],\#n            swiftSettings"#)

        let result = try EditorSupportManifest(source: source, path: "Package.swift").addingEditorSupport(toGame: "Demo")

        #expect(result.contains(Self.supportDependencies(imGuiPackage: "swift-imgui")))
        #expect(!result.contains(#"/ImGui")"#))
    }

    @Test func throwsNamingThePluginPackagePathItCannotFind() {
        let source = Self.manifest.replacingOccurrences(of: Self.pluginDependency, with: "")

        #expect(throws: EditorSupportManifestError.missing(part: "the path of the package 'FirebladeGamePlugin'", path: "Package.swift")) {
            try EditorSupportManifest(source: source, path: "Package.swift").addingEditorSupport(toGame: "Demo")
        }
    }

    @Test func leavesAManifestWithTheTargetUnchanged() throws {
        let once = try EditorSupportManifest(source: Self.manifest, path: "Package.swift").addingEditorSupport(toGame: "Demo")
        let twice = try EditorSupportManifest(source: once, path: "Package.swift").addingEditorSupport(toGame: "Demo")

        #expect(twice == once)
    }

    @Test func throwsNamingTheGameTargetItCannotFind() {
        #expect(throws: EditorSupportManifestError.missing(part: "target 'Other'", path: "Package.swift")) {
            try EditorSupportManifest(source: Self.manifest, path: "Package.swift").addingEditorSupport(toGame: "Other")
        }
    }

    @Test func throwsNamingTheProductsArrayItCannotFind() {
        let source = Self.manifest.replacingOccurrences(of: "products:", with: "libraries:")

        #expect(throws: EditorSupportManifestError.missing(part: "the products array of Package(...)", path: "Package.swift")) {
            try EditorSupportManifest(source: source, path: "Package.swift").addingEditorSupport(toGame: "Demo")
        }
    }

    @Test func throwsNamingTheEngineFlagsItCannotFind() {
        let source = Self.manifest.replacingOccurrences(of: "let engineLinkFlags", with: "let flags")

        #expect(throws: EditorSupportManifestError.missing(part: "the engineLinkFlags declaration", path: "Package.swift")) {
            try EditorSupportManifest(source: source, path: "Package.swift").addingEditorSupport(toGame: "Demo")
        }
    }

    @Test func throwsNamingThePluginPackageItCannotFind() {
        let source = Self.manifest.replacingOccurrences(of: #", package: "FirebladeGamePlugin""#, with: "")

        #expect(throws: EditorSupportManifestError.missing(part: "the FirebladeGamePlugin plugin of target 'Demo'", path: "Package.swift")) {
            try EditorSupportManifest(source: source, path: "Package.swift").addingEditorSupport(toGame: "Demo")
        }
    }

    private func product(of source: String) -> EditorSupportManifest {
        EditorSupportManifest(source: source, path: "Package.swift")
    }

    @Test func keepsATrailingCommaAndAddsOneAfterTheNewProduct() throws {
        let source = Self.manifest.replacingOccurrences(of: #"targets: ["Demo"])"#, with: #"targets: ["Demo"]),"#)

        let result = try product(of: source).addingEditorSupport(toGame: "Demo")

        #expect(result.contains(#"targets: ["Demo"]),"# + "\n        " + #".library(name: "DemoDevelopment", type: .dynamic, targets: ["Demo", "DemoEditorSupport"]),"#))
    }

    @Test func keepsATrailingCommentOnItsElement() throws {
        let source = Self.manifest.replacingOccurrences(of: #"targets: ["Demo"])"#, with: #"targets: ["Demo"]) // the shipped game"#)

        let result = try product(of: source).addingEditorSupport(toGame: "Demo")

        #expect(result.contains(#"targets: ["Demo"]), // the shipped game"# + "\n"))
        #expect(!result.contains("DemoEditorSupport\"]) //"))
    }

    private static let product = #".library(name: "Demo", type: .dynamic, targets: ["Demo"])"#
    private static let multiLineProducts = "[\n        " + product + "\n    ]"
    private static let development = #".library(name: "DemoDevelopment", type: .dynamic, targets: ["Demo", "DemoEditorSupport"])"#

    @Test func insertsIntoSingleLineArrays() throws {
        let source = Self.manifest.replacingOccurrences(of: Self.multiLineProducts, with: "[" + Self.product + "]")

        let result = try product(of: source).addingEditorSupport(toGame: "Demo")

        #expect(result.contains("products: [" + Self.product + ",\n        " + Self.development + "],"))
    }

    @Test(arguments: ["[]", "[ ]", "[\n    ]"])
    func insertsIntoAnEmptyProductsArray(empty: String) throws {
        let source = Self.manifest.replacingOccurrences(of: Self.multiLineProducts, with: empty)

        let result = try product(of: source).addingEditorSupport(toGame: "Demo")

        #expect(result.contains("products: [\n        " + Self.development + "\n    ],"))
    }

    private func temporaryManifest(_ text: String) throws -> (url: URL, cleanup: () -> Void) {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("Package.swift")
        try text.write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1_000_000)], ofItemAtPath: url.path)
        return (url, { try? FileManager.default.removeItem(at: directory) })
    }

    private func modificationDate(_ url: URL) throws -> Date? {
        try FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date
    }

    @Test func runWritesTheEditedManifest() throws {
        let (url, cleanup) = try temporaryManifest(Self.manifest)
        defer { cleanup() }

        try AddEditorSupportCommand.parse(["--manifest", url.path, "--game", "Demo"]).run()

        #expect(try String(contentsOf: url, encoding: .utf8).contains(#"name: "DemoEditorSupport""#))
    }

    @Test func runDoesNotRewriteAManifestThatHasTheTarget() throws {
        let done = try product(of: Self.manifest).addingEditorSupport(toGame: "Demo")
        let (url, cleanup) = try temporaryManifest(done)
        defer { cleanup() }

        try AddEditorSupportCommand.parse(["--manifest", url.path, "--game", "Demo"]).run()

        #expect(try modificationDate(url) == Date(timeIntervalSince1970: 1_000_000))
    }

    @Test func runLeavesTheFileUntouchedOnAnError() throws {
        let (url, cleanup) = try temporaryManifest(Self.manifest)
        defer { cleanup() }

        #expect(throws: EditorSupportManifestError.self) {
            try AddEditorSupportCommand.parse(["--manifest", url.path, "--game", "Other"]).run()
        }

        #expect(try String(contentsOf: url, encoding: .utf8) == Self.manifest)
        #expect(try modificationDate(url) == Date(timeIntervalSince1970: 1_000_000))
    }
}
