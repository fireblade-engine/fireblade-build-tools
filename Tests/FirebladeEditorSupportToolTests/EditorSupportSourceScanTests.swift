import Testing

@testable import FirebladeEditorSupportTool

@Suite struct EditorSupportSourceScanTests {
    private static let gameSource = """
    import FirebladeECS

    /// Moves along a path.
    @Component
    public struct Mover {
        /// Units per second.
        @Hint(.range(0...10), .step(0.5))
        public var speed = 1.0
        public var name: String = "mover"
        public var target: Int
        public let id = 7
        public static var shared = 0
        public var doubled: Int { target * 2 }
    }

    public struct Patrol { public var length = 3 }
    public class Guard {}
    public enum Mode { case idle, moving }
    """

    private func scan(editorSupport: String) -> EditorSupportSourceScan {
        EditorSupportSourceScan(
            gameSources: [EditorSupportSourceFile(path: "Game.swift", text: Self.gameSource)],
            editorSupportSources: [EditorSupportSourceFile(path: "Support.swift", text: editorSupport)]
        )
    }

    @Test func findsComponentWithDocCommentAndLocation() throws {
        let mover = try #require(scan(editorSupport: "").declarations.first { $0.name == "Mover" })

        #expect(mover.kind == .struct)
        #expect(mover.isComponent)
        #expect(mover.isPublic)
        #expect(mover.documentation == "Moves along a path.")
        #expect(mover.location == EditorSupportSourceScan.Location(file: "Game.swift", line: 5, column: 15))
    }

    @Test func findsStoredPropertiesOnly() throws {
        let mover = try #require(scan(editorSupport: "").declarations.first { $0.name == "Mover" })

        #expect(mover.properties.map(\.name) == ["speed", "name", "target", "id"])
    }

    @Test func recordsTypeTextInitialValueAndDocumentation() throws {
        let mover = try #require(scan(editorSupport: "").declarations.first { $0.name == "Mover" })
        let speed = try #require(mover.properties.first { $0.name == "speed" })
        let name = try #require(mover.properties.first { $0.name == "name" })
        let target = try #require(mover.properties.first { $0.name == "target" })

        #expect(speed.typeText == nil)
        #expect(speed.hasInitialValue)
        #expect(speed.documentation == "Units per second.")
        #expect(speed.location == EditorSupportSourceScan.Location(file: "Game.swift", line: 8, column: 16))
        #expect(name.typeText == "String")
        #expect(name.hasInitialValue)
        #expect(target.typeText == "Int")
        #expect(!target.hasInitialValue)
        #expect(target.documentation == nil)
    }

    @Test func recordsHintArgumentsAsWritten() throws {
        let mover = try #require(scan(editorSupport: "").declarations.first { $0.name == "Mover" })
        let speed = try #require(mover.properties.first { $0.name == "speed" })
        let name = try #require(mover.properties.first { $0.name == "name" })

        #expect(speed.hintArguments.map(\.text) == [".range(0...10)", ".step(0.5)"])
        #expect(speed.hintArguments.map(\.line) == [7, 7])
        #expect(name.hintArguments.isEmpty)
    }

    @Test func recordsWritability() throws {
        let mover = try #require(scan(editorSupport: "").declarations.first { $0.name == "Mover" })

        #expect(try #require(mover.properties.first { $0.name == "speed" }).isWritable)
        #expect(try !#require(mover.properties.first { $0.name == "id" }).isWritable)
    }

    @Test(arguments: [
        "extension Patrol: EditorRepresentable {}",
        "extension Patrol: @retroactive EditorRepresentable {}",
        "extension Patrol: FirebladeEditorSupport.EditorRepresentable {}"
    ])
    func resolvesEmptyConformanceToGameStruct(source: String) throws {
        let conformance = try #require(scan(editorSupport: source).conformances.first)

        #expect(conformance.typeName == "Patrol")
        #expect(conformance.declaration?.kind == .struct)
        #expect(conformance.location == EditorSupportSourceScan.Location(file: "Support.swift", line: 1, column: 11))
    }

    @Test func resolvesClassAndEnumConformances() {
        let result = scan(editorSupport: "extension Guard: EditorRepresentable {}\nextension Mode: EditorRepresentable {}")

        #expect(result.conformances.map { $0.declaration?.kind } == [.class, .enum])
    }

    @Test func leavesTypesOutsideTheGameUnresolved() throws {
        let conformance = try #require(scan(editorSupport: "extension Int: @retroactive EditorRepresentable {}").conformances.first)

        #expect(conformance.declaration == nil)
    }

    @Test func ignoresConformancesWithMembersAndOtherProtocols() {
        let result = scan(editorSupport: """
        extension Mode: EditorRepresentable { public static var editorRepresentation: Int { 1 } }
        extension Patrol: Equatable {}
        """)

        #expect(result.conformances.isEmpty)
    }

    @Test func resolvesQualifiedConformanceToTheNestedTypeNotASameNamedOne() throws {
        let game = """
        public struct Patrol {}
        public enum EditorShowcase {
            public class Patrol {}
        }
        extension EditorShowcase {
            public struct Inner {}
        }
        """
        let result = EditorSupportSourceScan(
            gameSources: [EditorSupportSourceFile(path: "Game.swift", text: game)],
            editorSupportSources: [EditorSupportSourceFile(path: "Support.swift", text: """
            extension EditorShowcase.Patrol: EditorRepresentable {}
            extension Patrol: EditorRepresentable {}
            extension EditorShowcase.Inner: EditorRepresentable {}
            """)]
        )

        #expect(result.declarations.map(\.name) == ["Patrol", "EditorShowcase", "EditorShowcase.Patrol", "EditorShowcase.Inner"])
        #expect(result.conformances.map { $0.declaration?.kind } == [.class, .struct, .struct])
        #expect(result.conformances.map { $0.declaration?.name } == ["EditorShowcase.Patrol", "Patrol", "EditorShowcase.Inner"])
    }

    @Test func recordsOnlyPropertiesTheEditorSupportModuleCanRead() throws {
        let game = """
        public struct Mixed {
            public var open1 = 1
            var internal1 = 2
            internal var internal2 = 3
            private var hidden = 4
            fileprivate var hidden2 = 5
            package var packaged = 6
            public private(set) var readOnlyOutside = 7
            private(set) public var alsoReadable = 8
        }
        """
        let result = EditorSupportSourceScan(gameSources: [EditorSupportSourceFile(path: "Game.swift", text: game)], editorSupportSources: [])

        #expect(try #require(result.declarations.first).properties.map(\.name) == ["open1", "readOnlyOutside", "alsoReadable"])
    }
}
