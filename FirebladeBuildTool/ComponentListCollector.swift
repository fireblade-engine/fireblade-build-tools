import SwiftParser
import SwiftSyntax
import ToolSupport

/// Records the type declarations and extensions of one file with what the component list needs to know about each.
final class ComponentListCollector: SyntaxVisitor {
    private(set) var declarations: [Declaration] = []
    /// Extensions, which can make the types declared inside them private or generic.
    private(set) var extensions: [Declaration] = []
    /// What an application type inherits, as it can be written in the application's sources.
    private static let applicationProtocols: Set = [
        "GameApplication", "Fireblade.GameApplication", "Application", "Fireblade.Application", "ApplicationProviding", "Fireblade.ApplicationProviding"
    ]
    private let file: String
    private let converter: SourceLocationConverter

    private init(file: SwiftSourceFile, tree: SourceFileSyntax) {
        self.file = file.path
        converter = SourceLocationConverter(fileName: file.path, tree: tree)
        super.init(viewMode: .sourceAccurate)
    }

    static func collect(_ file: SwiftSourceFile) -> ComponentListCollector {
        let tree = Parser.parse(source: file.text)
        let collector = ComponentListCollector(file: file, tree: tree)
        collector.walk(tree)
        return collector
    }

    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        record(node, name: node.name, generics: node.genericParameterClause, inheritance: node.inheritanceClause)
    }

    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        record(node, name: node.name, generics: node.genericParameterClause, inheritance: node.inheritanceClause)
    }

    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
        record(node, name: node.name, generics: node.genericParameterClause, inheritance: nil)
    }

    override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
        record(node, name: node.name, generics: node.genericParameterClause, inheritance: nil)
    }

    override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
        let extended = node.extendedType.trimmedDescription
        var problem = Self.accessProblem(node.modifiers)
        if problem == nil, extended.contains("<") {
            problem = "generic"
        }
        extensions.append(declaration(Syntax(node), name: extended, at: node.extendedType, problem: problem, isComponent: false, isApplication: false))
        return .visitChildren
    }

    private func record(
        _ node: some DeclGroupSyntax, name: TokenSyntax, generics: GenericParameterClauseSyntax?, inheritance: InheritanceClauseSyntax?
    ) -> SyntaxVisitorContinueKind {
        let inherited = inheritance?.inheritedTypes.map { Self.name(of: $0.type) }
        let isApplication = inherited?.contains { Self.applicationProtocols.contains($0) } == true
        let isComponent = node.attributes.contains { $0.as(AttributeSyntax.self).map(Self.isComponent) == true }
        var problem = Self.accessProblem(node.modifiers)
        if problem == nil, generics != nil {
            problem = "generic"
        }
        declarations.append(declaration(Syntax(node), name: name.text, at: name, problem: problem, isComponent: isComponent, isApplication: isApplication))
        return .visitChildren
    }

    /// The declaration of `node`, qualified by the types and extensions around it and with the `#if` condition it is under.
    private func declaration(
        _ node: Syntax, name: String, at token: some SyntaxProtocol, problem: String?, isComponent: Bool, isApplication: Bool
    ) -> Declaration {
        var path = [name]
        var conditions: [String] = []
        var isLocal = false
        var current = node
        while let parent = current.parent {
            if let group = parent.asProtocol((any NamedDeclSyntax).self), parent.asProtocol((any DeclGroupSyntax).self) != nil {
                path.insert(group.name.text, at: 0)
            } else if let around = parent.as(ExtensionDeclSyntax.self) {
                path.insert(around.extendedType.trimmedDescription, at: 0)
            } else if parent.is(CodeBlockSyntax.self) || parent.is(ClosureExprSyntax.self) || parent.is(AccessorBlockSyntax.self) {
                isLocal = true
            } else if let clause = parent.as(IfConfigClauseSyntax.self) {
                conditions.insert(Self.condition(of: clause), at: 0)
            }
            current = parent
        }
        let place = converter.location(for: token.positionAfterSkippingLeadingTrivia)
        return Declaration(
            name: path.joined(separator: "."), shortName: name, file: file, line: place.line, column: place.column,
            condition: conditions.isEmpty ? nil : conditions.joined(separator: " && "),
            problem: problem, isLocal: isLocal, isComponent: isComponent, isApplication: isApplication
        )
    }

    /// The condition under which `clause` is compiled: none of the clauses before it, and its own.
    private static func condition(of clause: IfConfigClauseSyntax) -> String {
        guard let clauses = clause.parent?.as(IfConfigClauseListSyntax.self) else {
            return "true"
        }
        var terms: [String] = []
        for other in clauses {
            let isOwn = other.id == clause.id
            if let text = other.condition?.trimmedDescription {
                terms.append(isOwn ? "(\(text))" : "!(\(text))")
            }
            if isOwn {
                break
            }
        }
        return terms.joined(separator: " && ")
    }

    private static func accessProblem(_ modifiers: DeclModifierListSyntax) -> String? {
        modifiers.map(\.name.text).first { $0 == "private" || $0 == "fileprivate" }
    }

    /// Whether `attribute` is `@Component`, also when it names its module (`@FirebladeECSMacros.Component`).
    private static func isComponent(_ attribute: AttributeSyntax) -> Bool {
        if let qualified = attribute.attributeName.as(MemberTypeSyntax.self) {
            return qualified.name.text == "Component"
        }
        return attribute.attributeName.as(IdentifierTypeSyntax.self)?.name.text == "Component"
    }

    /// A type as written, without attributes such as `@preconcurrency`.
    private static func name(of type: TypeSyntax) -> String {
        guard let attributed = type.as(AttributedTypeSyntax.self) else {
            return type.trimmedDescription
        }
        return name(of: attributed.baseType)
    }
}

extension ComponentListCollector {
    /// A type declaration or extension of the module.
    struct Declaration {
        /// Qualified by the types and extensions around it, as generated code must spell it.
        let name: String
        let shortName: String
        let file: String
        let line: Int
        let column: Int
        /// The `#if` condition the declaration is compiled under; `nil` when it always is.
        let condition: String?
        /// `private`, `fileprivate` or `generic`, when the declaration itself cannot be named from another file.
        let problem: String?
        /// Declared in a function body, closure or accessor.
        let isLocal: Bool
        let isComponent: Bool
        /// A class or struct that is an application, such as the game.
        let isApplication: Bool

        func diagnostic(_ message: String) -> SourceDiagnostic {
            SourceDiagnostic(file: file, line: line, column: column, message: message)
        }
    }
}
