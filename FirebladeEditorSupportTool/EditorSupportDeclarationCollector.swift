import SwiftParser
import SwiftSyntax
import ToolSupport

/// Walks one parsed file and records its type declarations and empty `EditorRepresentable` conformances.
final class EditorSupportDeclarationCollector: SyntaxVisitor {
    private(set) var declarations: [EditorSupportSourceScan.Declaration] = []
    private(set) var conformances: [EditorSupportSourceScan.Conformance] = []
    /// Initializers declared in extensions, with the name of the extended type as written.
    private(set) var extensionInitializers: [(typeName: String, initializer: EditorSupportSourceScan.Initializer)] = []
    /// The names of the types and extensions around the node being visited, outermost first.
    private var scope: [String] = []
    private let file: String
    private let converter: SourceLocationConverter

    private init(file: SwiftSourceFile, tree: SourceFileSyntax) {
        self.file = file.path
        converter = SourceLocationConverter(fileName: file.path, tree: tree)
        super.init(viewMode: .sourceAccurate)
    }

    static func collect(_ file: SwiftSourceFile) -> EditorSupportDeclarationCollector {
        let tree = Parser.parse(source: file.text)
        let collector = EditorSupportDeclarationCollector(file: file, tree: tree)
        collector.walk(tree)
        return collector
    }

    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        record(.struct, node: node, name: node.name)
        scope.append(node.name.text)
        return .visitChildren
    }

    override func visitPost(_ node: StructDeclSyntax) {
        scope.removeLast()
    }

    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        record(.class, node: node, name: node.name)
        scope.append(node.name.text)
        return .visitChildren
    }

    override func visitPost(_ node: ClassDeclSyntax) {
        scope.removeLast()
    }

    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
        record(.enum, node: node, name: node.name)
        scope.append(node.name.text)
        return .visitChildren
    }

    override func visitPost(_ node: EnumDeclSyntax) {
        scope.removeLast()
    }

    override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
        let extended = (scope + [node.extendedType.trimmedDescription]).joined(separator: ".")
        scope.append(node.extendedType.trimmedDescription)
        for member in node.memberBlock.members {
            if let initializer = member.decl.as(InitializerDeclSyntax.self) {
                extensionInitializers.append((extended, Self.initializer(initializer, isInExtension: true)))
            }
        }
        guard node.memberBlock.members.isEmpty,
              node.inheritanceClause?.inheritedTypes.contains(where: { Self.typeName(of: $0.type) == "EditorRepresentable" }) == true
        else {
            return .visitChildren
        }
        conformances.append(.init(
            typeName: node.extendedType.trimmedDescription,
            declaration: nil,
            location: location(of: node.extendedType)
        ))
        return .visitChildren
    }

    override func visitPost(_ node: ExtensionDeclSyntax) {
        scope.removeLast()
    }

    private func record(_ kind: EditorSupportSourceScan.Kind, node: some DeclGroupSyntax, name: TokenSyntax) {
        declarations.append(.init(
            kind: kind,
            name: (scope + [name.text]).joined(separator: "."),
            location: location(of: name),
            isPublic: node.modifiers.contains { $0.name.tokenKind == .keyword(.public) || $0.name.tokenKind == .keyword(.open) },
            isComponent: !Self.attributes(node.attributes, named: "Component").isEmpty,
            documentation: Self.documentation(of: node),
            inheritedTypes: Self.inheritedTypeNames(node.inheritanceClause),
            hasAssociatedValues: node.memberBlock.members.contains { member in
                member.decl.as(EnumCaseDeclSyntax.self)?.elements.contains { $0.parameterClause != nil } == true
            },
            initializers: node.memberBlock.members.compactMap { $0.decl.as(InitializerDeclSyntax.self) }.map { Self.initializer($0, isInExtension: false) },
            properties: node.memberBlock.members.flatMap { storedProperties(of: $0.decl) }
        ))
    }

    private static func initializer(_ node: InitializerDeclSyntax, isInExtension: Bool) -> EditorSupportSourceScan.Initializer {
        let parameters = node.signature.parameterClause.parameters
        return .init(
            labels: parameters.map(\.firstName.text),
            isFailable: node.optionalMark != nil,
            isAccessible: node.modifiers.contains {
                [.keyword(.public), .keyword(.open), .keyword(.package)].contains($0.name.tokenKind)
            },
            isPrivate: node.modifiers.contains {
                [.keyword(.private), .keyword(.fileprivate)].contains($0.name.tokenKind)
            },
            isThrowingOrAsync: node.signature.effectSpecifiers?.throwsClause != nil || node.signature.effectSpecifiers?.asyncSpecifier != nil,
            hasOnlyDefaultedParameters: parameters.allSatisfy { $0.defaultValue != nil || $0.ellipsis != nil },
            isInExtension: isInExtension
        )
    }

    private func storedProperties(of declaration: DeclSyntax) -> [EditorSupportSourceScan.Property] {
        // Generated code names a property by key path from another module, so only `public` and `open` ones can be described.
        guard let variable = declaration.as(VariableDeclSyntax.self),
              !variable.modifiers.contains(where: { $0.name.tokenKind == .keyword(.static) || $0.name.tokenKind == .keyword(.class) }),
              variable.modifiers.contains(where: { ($0.name.tokenKind == .keyword(.public) || $0.name.tokenKind == .keyword(.open)) && $0.detail == nil })
        else {
            return []
        }
        let hintArguments = Self.attributes(variable.attributes, named: "Hint").flatMap { attribute -> [EditorSupportSourceScan.HintArgument] in
            guard case let .argumentList(arguments) = attribute.arguments else { return [] }
            return arguments.map { argument in
                let place = location(of: argument.expression)
                return .init(text: argument.expression.trimmedDescription, line: place.line, column: place.column)
            }
        }
        return variable.bindings.compactMap { binding in
            guard let pattern = binding.pattern.as(IdentifierPatternSyntax.self), Self.isStored(binding.accessorBlock) else {
                return nil
            }
            return .init(
                name: pattern.identifier.text,
                typeText: binding.typeAnnotation?.type.trimmedDescription,
                initialValueText: binding.initializer?.value.trimmedDescription,
                isWritable: variable.bindingSpecifier.tokenKind == .keyword(.var),
                documentation: Self.documentation(of: variable),
                location: location(of: pattern),
                hintArguments: hintArguments
            )
        }
    }

    private func location(of node: some SyntaxProtocol) -> EditorSupportSourceScan.Location {
        let place = converter.location(for: node.positionAfterSkippingLeadingTrivia)
        return .init(file: file, line: place.line, column: place.column)
    }

    /// A property with no accessor block, or with only observers, holds a value.
    private static func isStored(_ block: AccessorBlockSyntax?) -> Bool {
        guard let block else { return true }
        guard case let .accessors(accessors) = block.accessors else { return false }
        return accessors.allSatisfy { $0.accessorSpecifier.tokenKind == .keyword(.willSet) || $0.accessorSpecifier.tokenKind == .keyword(.didSet) }
    }

    private static func attributes(_ list: AttributeListSyntax, named name: String) -> [AttributeSyntax] {
        list.compactMap { $0.as(AttributeSyntax.self) }.filter { $0.attributeName.trimmedDescription == name }
    }

    private static func inheritedTypeNames(_ clause: InheritanceClauseSyntax?) -> [String] {
        guard let clause else { return [] }
        return clause.inheritedTypes.map { typeName(of: $0.type) }
    }

    /// The last component of a type, without `@retroactive`: `FirebladeEditorSupport.EditorRepresentable` is `EditorRepresentable`.
    private static func typeName(of type: TypeSyntax) -> String {
        if let attributed = type.as(AttributedTypeSyntax.self) {
            return typeName(of: attributed.baseType)
        }
        if let member = type.as(MemberTypeSyntax.self) {
            return member.name.text
        }
        return type.trimmedDescription
    }

    /// The `///` lines directly above a declaration, without the slashes.
    private static func documentation(of node: some SyntaxProtocol) -> String? {
        let lines = node.leadingTrivia.compactMap { piece -> String? in
            guard case let .docLineComment(text) = piece else { return nil }
            let body = text.dropFirst(3)
            return String(body.first == " " ? body.dropFirst() : body)
        }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }
}
