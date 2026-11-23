import Testing

@testable import FirebladeEditorSupportTool

@Suite struct EditorSupportDiagnosticTests {
    @Test func rendersFileLineColumnAndMessage() {
        let diagnostic = EditorSupportDiagnostic(file: "Sources/Game/Enemy.swift", line: 12, column: 5, message: "Patrol must be public")

        #expect(diagnostic.description == "Sources/Game/Enemy.swift:12:5: error: Patrol must be public")
    }

    private func diagnostics(game: String, support: String = "") -> [String] {
        let scan = EditorSupportSourceScan(
            gameSources: [EditorSupportSourceFile(path: "Game.swift", text: game)],
            editorSupportSources: [EditorSupportSourceFile(path: "Support.swift", text: support)]
        )
        do {
            let source = try EditorDescriptionEmitter(imports: [], isRetroactive: false)
                .emit(
                    components: scan.declarations.filter(\.isComponent),
                    composites: scan.conformances.compactMap(\.declaration),
                    editorSupportTypes: scan.editorSupportDeclarations
                )
            return source.hasPrefix("// Generated") ? [] : ["unexpected output"]
        } catch {
            return error.diagnostics.map(\.description)
        }
    }

    @Test func rejectsNonPublicComposite() {
        let result = diagnostics(game: """
        struct Patrol: DefaultInitializable {
            var length = 3
            init() {}
        }
        """, support: "extension Patrol: EditorRepresentable {}")

        #expect(result == ["Game.swift:1:8: error: 'Patrol' must be public so the editor support target can describe it"])
    }

    @Test func rejectsNonPublicComponent() {
        let result = diagnostics(game: "@Component\nstruct Mover {}")

        #expect(result == ["Game.swift:2:8: error: 'Mover' must be public so the editor support target can describe it"])
    }

    @Test func rejectsCompositeWithoutConstructionPath() {
        let result = diagnostics(game: """
        public struct Patrol {
            public var length = 3
        }
        """, support: "extension Patrol: EditorRepresentable {}")

        #expect(result == [
            "Game.swift:1:15: error: 'Patrol' cannot be built by the editor: conform it to DefaultInitializable with only var properties, "
                + "or give it a public or package initializer with the labels of its stored properties and no initial values"
        ])
    }

    @Test func rejectsClassAndEnumWithAssociatedValues() {
        let result = diagnostics(game: """
        public class Guard {}
        public enum Shape { case circle(Int) }
        public enum Mode { case idle }
        """, support: """
        extension Guard: EditorRepresentable {}
        extension Shape: EditorRepresentable {}
        extension Mode: EditorRepresentable {}
        """)

        #expect(result == [
            "Game.swift:1:14: error: 'Guard' is a class and cannot be described by an empty EditorRepresentable conformance",
            "Game.swift:2:13: error: 'Shape' is an enumeration with associated values and cannot be described by an empty EditorRepresentable conformance"
        ])
    }

    @Test func rejectsHintGivenTwiceOnOneProperty() {
        let result = diagnostics(game: """
        @Component
        public struct Mover {
            @Hint(.range(0...1), .range(0...2))
            public var speed = 1.0
        }
        """)

        #expect(result == ["Game.swift:3:26: error: Hint 'range' is given more than once on 'speed'"])
    }

    @Test(arguments: ["0", "-1", "someStep", "1.5 + 1"])
    func rejectsStepThatIsNotAPositiveLiteral(step: String) {
        let result = diagnostics(game: """
        @Component
        public struct Mover {
            @Hint(.step(\(step)))
            public var speed = 1.0
        }
        """)

        #expect(result == ["Game.swift:3:11: error: Hint 'step' of 'speed' must be a positive number literal"])
    }

    @Test(arguments: ["1", "0.5", "1_000"])
    func acceptsPositiveStepLiteral(step: String) {
        let result = diagnostics(game: """
        @Component
        public struct Mover {
            @Hint(.step(\(step)))
            public var speed = 1.0
        }
        """)

        #expect(result.isEmpty)
    }

    @Test func rejectsRangeBoundThatIsNotFiniteInTheAnnotatedType() {
        let result = diagnostics(game: """
        @Component
        public struct Mover {
            @Hint(.range(0...1e50))
            public var speed: Float = 1
        }
        """)

        #expect(result == ["Game.swift:3:11: error: Hint 'range' of 'speed': the bound 1e50 is not finite as Float"])
    }

    @Test func readsDoubleFromAFloatLiteralInitializer() {
        let result = diagnostics(game: """
        @Component
        public struct Mover {
            @Hint(.range(0...1e999))
            public var speed = 1.0
        }
        """)

        #expect(result == ["Game.swift:3:11: error: Hint 'range' of 'speed': the bound 1e999 is not finite as Double"])
    }

    @Test(arguments: [
        "@Hint(.range(0...1e50)) public var speed = 1",
        "@Hint(.range(0...Self.limit)) public var speed: Float = 1",
        "@Hint(.range(0...1e50)) public var speed: Double = 1",
        "@Hint(.range(...1e30)) public var speed: Float = 1"
    ])
    func acceptsRangesThatAreFiniteOrNotChecked(declaration: String) {
        let result = diagnostics(game: "@Component\npublic struct Mover {\n    \(declaration)\n}")

        #expect(result.isEmpty)
    }

    @Test func rejectsCompositeWhoseOnlyInitializerIsFailable() {
        let result = diagnostics(game: """
        public struct Patrol {
            public var length: Int
            public init?(length: Int) { self.length = length }
        }
        """, support: "extension Patrol: EditorRepresentable {}")

        #expect(result.count == 1)
        #expect(result.first?.contains("'Patrol' cannot be built by the editor") == true)
    }

    private static let widgetComponent = """
    @Component
    public struct Gauge {
        @Hint(.widget("GaugeWidget"))
        public var fill = 0.5
    }
    """

    @Test(arguments: [
        "struct GaugeWidget: EditorWidget {}",
        "struct GaugeWidget: EditorWidget { init() {} }",
        "struct GaugeWidget: EditorWidget { public init() {} }",
        "struct GaugeWidget: EditorWidget { init(scale: Int = 2, name: String = \"a\") {} }",
        "struct GaugeWidget: EditorWidget {}\nextension GaugeWidget { init() {} }",
        "final class GaugeWidget: EditorWidget { var scale = 2 }"
    ])
    func acceptsWidgetWithInit(widget: String) {
        #expect(diagnostics(game: Self.widgetComponent, support: widget).isEmpty)
    }

    @Test(arguments: [
        "struct GaugeWidget: EditorWidget { init(scale: Int) {} }",
        "struct GaugeWidget: EditorWidget { init?() {} }",
        "struct GaugeWidget: EditorWidget { private init() {} }",
        "struct GaugeWidget: EditorWidget { fileprivate init() {} }",
        "struct GaugeWidget: EditorWidget { init() throws {} }",
        "struct GaugeWidget: EditorWidget { init() async {} }",
        "struct GaugeWidget: EditorWidget { init(scale: Int = 2, name: String) {} }",
        "struct GaugeWidget: EditorWidget { var scale = 2\n    init(scale: Int) { self.scale = scale } }\nextension GaugeWidget { private init() {} }",
        "final class GaugeWidget: EditorWidget { public var scale: Int }"
    ])
    func rejectsWidgetWithoutInit(widget: String) {
        let result = diagnostics(game: Self.widgetComponent, support: widget)

        #expect(result == ["Game.swift:3:11: error: Widget 'GaugeWidget' of 'fill' needs an init() without arguments"])
    }

    @Test func rejectsWidgetThatTheEditorSupportTargetDoesNotDeclare() {
        let result = diagnostics(game: Self.widgetComponent)

        #expect(result == ["Game.swift:3:11: error: Widget 'GaugeWidget' of 'fill' is not declared in the editor support target"])
    }

    @Test func rejectsWidgetNameThatIsNotAStringLiteral() {
        let result = diagnostics(game: "@Component\npublic struct Gauge {\n    @Hint(.widget(name))\n    public var fill = 0.5\n}")

        #expect(result == ["Game.swift:3:11: error: Hint 'widget' of 'fill' must name its widget type with a string literal"])
    }
}
