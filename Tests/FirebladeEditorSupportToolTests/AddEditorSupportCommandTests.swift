import Foundation
import Testing

@testable import FirebladeEditorSupportTool

@Suite struct AddEditorSupportCommandTests {
    /// The manifest of a game without editor support.
    private static let manifest = """
    // swift-tools-version: 6.2.0
    import PackageDescription

    var engineSwiftFlags = ["-I", "products"]
    let engineLibraries = "products"
    let engineLinkFlags = ["-L", engineLibraries, "-lFireblade"]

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

    /// The manifest `fireforge game new` writes, indented by two spaces, so that a copy with the wrong indentation is noticed.
    private static let template = EditorSupportManifest(source: """
    // swift-tools-version: 6.2.0
    import PackageDescription

    var engineSwiftFlags = ["-I", "products"]
    let engineLibraries = "products"

    let package = Package(
      name: "Demo",
      products: [
        .library(name: "Demo", type: .dynamic, targets: ["Demo"]),
        \(development)
      ],
      dependencies: [
        .package(path: "Caches/SDK/FirebladeGamePlugin"),
        .package(path: "Caches/SDK/FirebladeComponentListPlugin"),
        .package(path: "Caches/SDK/ImGui")
      ],
      targets: [
        .target(name: "Demo"),
        .target(
          name: "DemoEditorSupport",
          dependencies: [
            "Demo",
            .product(name: "ImGui", package: "ImGui")
          ],
          swiftSettings: [.unsafeFlags(engineSwiftFlags)],
          // The game target links the engine.
          linkerSettings: [.unsafeFlags(["-L", engineLibraries, "-lFirebladeEditorSupport"])],
          plugins: [
            .plugin(name: "FirebladeEditorSupportPlugin", package: "FirebladeGamePlugin")
          ]
        )
      ]
    )
    """, path: "New/Package.swift")

    /// `source` with what a new game has and it lacks.
    private func adding(to source: String, game: String = "Demo", from template: EditorSupportManifest = Self.template) throws -> String {
        try EditorSupportManifest(source: source, path: "Package.swift").addingEditorSupport(toGame: game, from: template)
    }

    @Test func copiesTheTargetOfTheTemplateBehindTheGameTarget() throws {
        let result = try adding(to: Self.manifest)

        #expect(result.contains("""
                ),
                .target(
                  name: "DemoEditorSupport",
                  dependencies: [
                    "Demo",
                    .product(name: "ImGui", package: "ImGui")
                  ],
                  swiftSettings: [.unsafeFlags(engineSwiftFlags)],
                  // The game target links the engine.
                  linkerSettings: [.unsafeFlags(["-L", engineLibraries, "-lFirebladeEditorSupport"])],
                  plugins: [
                    .plugin(name: "FirebladeEditorSupportPlugin", package: "FirebladeGamePlugin")
                  ]
                ),
                .testTarget(
        """))
        #expect(result.contains(Self.development))
    }

    private static let pluginDependency = #".package(path: "Caches/FirebladeEngineProducts/FirebladeGamePlugin")"#

    @Test func listsOnlyThePackagesTheTargetUses() throws {
        let result = try adding(to: Self.manifest)

        #expect(result.contains(Self.pluginDependency + ",\n        " + #".package(path: "Caches/SDK/ImGui")"# + "\n    ],"))
    }

    @Test(arguments: [#".package(path: "Libraries/imgui")"#, #".package(name: "ImGui", path: "Libraries/Gui")"#, #".package(url: "https://example.com/ImGui.git", exact: "1.0.0")"#])
    func keepsAListedPackage(listed: String) throws {
        let source = Self.manifest.replacingOccurrences(of: Self.pluginDependency, with: Self.pluginDependency + ",\n        " + listed)

        #expect(try adding(to: source).contains(listed + "\n    ],"))
    }

    @Test func listsSeveralPackages() throws {
        let source = Self.manifest.replacingOccurrences(of: Self.pluginDependency, with: "")

        let result = try adding(to: source)

        #expect(result.contains("""
            dependencies: [
                .package(path: "Caches/SDK/FirebladeGamePlugin"),
                .package(path: "Caches/SDK/ImGui")
            ],
        """))
    }

    @Test func refusesAManifestThatTakesAProductFromAnotherPackage() {
        let source = Self.manifest.replacingOccurrences(
            of: "            swiftSettings", with: #"            dependencies: [.product(name: "ImGui", package: "swift-imgui")],"# + "\n            swiftSettings"
        )

        #expect(throws: EditorSupportManifestError.missing(part: "product 'ImGui' from the package 'ImGui', it takes it from 'swift-imgui'", path: "Package.swift")) {
            try adding(to: source)
        }
    }

    @Test func refusesATemplateWithoutTheTarget() {
        let template = EditorSupportManifest(source: Self.manifest, path: "New/Package.swift")

        #expect(throws: EditorSupportManifestError.missing(part: "product 'DemoDevelopment'", path: "New/Package.swift")) {
            try adding(to: Self.manifest, from: template)
        }
    }

    @Test func leavesAManifestWithTheTargetUnchanged() throws {
        let once = try adding(to: Self.manifest)
        let twice = try adding(to: once)

        #expect(twice == once)
    }

    @Test func throwsNamingTheGameTargetItCannotFind() {
        #expect(throws: EditorSupportManifestError.missing(part: "target 'Other'", path: "Package.swift")) {
            try adding(to: Self.manifest, game: "Other")
        }
    }

    @Test func throwsNamingTheProductsArrayItCannotFind() {
        let source = Self.manifest.replacingOccurrences(of: "products:", with: "libraries:")

        #expect(throws: EditorSupportManifestError.missing(part: "products array of Package(...)", path: "Package.swift")) {
            try adding(to: source)
        }
    }

    @Test(arguments: ["let engineLibraries", "var engineSwiftFlags"])
    func refusesAManifestWithoutADeclarationTheTargetUses(declaration: String) {
        let source = Self.manifest.replacingOccurrences(of: declaration, with: "let renamed")

        #expect(throws: EditorSupportManifestError.missing(part: "declaration of \(declaration.dropFirst(4))", path: "Package.swift")) {
            try adding(to: source)
        }
    }

    @Test func keepsATrailingCommaAndAddsOneAfterTheNewProduct() throws {
        let source = Self.manifest.replacingOccurrences(of: #"targets: ["Demo"])"#, with: #"targets: ["Demo"]),"#)

        let result = try adding(to: source)

        #expect(result.contains(#"targets: ["Demo"]),"# + "\n        " + #".library(name: "DemoDevelopment", type: .dynamic, targets: ["Demo", "DemoEditorSupport"]),"#))
    }

    @Test func keepsATrailingCommentOnItsElement() throws {
        let source = Self.manifest.replacingOccurrences(of: #"targets: ["Demo"])"#, with: #"targets: ["Demo"]) // the shipped game"#)

        let result = try adding(to: source)

        #expect(result.contains(#"targets: ["Demo"]), // the shipped game"# + "\n"))
        #expect(!result.contains("DemoEditorSupport\"]) //"))
    }

    private static let product = #".library(name: "Demo", type: .dynamic, targets: ["Demo"])"#
    private static let multiLineProducts = "[\n        " + product + "\n    ]"
    private static let development = #".library(name: "DemoDevelopment", type: .dynamic, targets: ["Demo", "DemoEditorSupport"])"#

    @Test func insertsIntoSingleLineArrays() throws {
        let source = Self.manifest.replacingOccurrences(of: Self.multiLineProducts, with: "[" + Self.product + "]")

        let result = try adding(to: source)

        #expect(result.contains("products: [" + Self.product + ",\n        " + Self.development + "],"))
    }

    @Test(arguments: ["[]", "[ ]", "[\n    ]"])
    func insertsIntoAnEmptyProductsArray(empty: String) throws {
        let source = Self.manifest.replacingOccurrences(of: Self.multiLineProducts, with: empty)

        let result = try adding(to: source)

        #expect(result.contains("products: [\n        " + Self.development + "\n    ],"))
    }

    /// Runs the command on the manifest at `url`, with the template as a file next to it.
    private func run(on url: URL, game: String) throws {
        let template = url.deletingLastPathComponent().appendingPathComponent("Template.swift")
        try Self.template.source.write(to: template, atomically: true, encoding: .utf8)
        try AddEditorSupportCommand.parse(["--manifest", url.path, "--game", game, "--template", template.path]).run()
    }

    @Test func requiresATemplate() {
        #expect(throws: (any Error).self) { try AddEditorSupportCommand.parse(["--manifest", "Package.swift", "--game", "Demo"]) }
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

        try run(on: url, game: "Demo")

        #expect(try String(contentsOf: url, encoding: .utf8).contains(#"name: "DemoEditorSupport""#))
    }

    @Test func runDoesNotRewriteAManifestThatHasTheTarget() throws {
        let done = try adding(to: Self.manifest)
        let (url, cleanup) = try temporaryManifest(done)
        defer { cleanup() }

        try run(on: url, game: "Demo")

        #expect(try modificationDate(url) == Date(timeIntervalSince1970: 1_000_000))
    }

    @Test func runLeavesTheFileUntouchedOnAnError() throws {
        let (url, cleanup) = try temporaryManifest(Self.manifest)
        defer { cleanup() }

        #expect(throws: EditorSupportManifestError.self) {
            try run(on: url, game: "Other")
        }

        #expect(try String(contentsOf: url, encoding: .utf8) == Self.manifest)
        #expect(try modificationDate(url) == Date(timeIntervalSince1970: 1_000_000))
    }
}
