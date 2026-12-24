import SwiftParser
import SwiftSyntax

/// The `Package.swift` of a game, edited in place as text so that everything the author wrote stays as written.
struct EditorSupportManifest {
    let source: String
    let path: String

    /// Returns the manifest with the `<game>Development` product and the `<game>EditorSupport` target of `template` added, each only when
    /// missing; a manifest that has them comes back unchanged.
    ///
    /// The template is the manifest of a new game with the same name, so an older game gets exactly what a new one has. A package that the
    /// target uses is listed as in the template when the manifest does not list it.
    ///
    /// - Throws: `EditorSupportManifestError.missing` for a manifest or template of another shape, and when the target would not mean the same
    ///   in the manifest: it lacks a declaration that the target uses, or takes a product of the target from another package.
    func addingEditorSupport(toGame game: String, from template: EditorSupportManifest) throws -> String {
        let package = try packageDeclaration()
        let templatePackage = try template.packageDeclaration()
        let products = try array("products", of: package)
        let targets = try array("targets", of: package)
        guard let gameTarget = Self.element(named: game, in: targets) else {
            throw missing("target '\(game)'")
        }
        let development = "\(game)Development"
        let support = "\(game)EditorSupport"
        var edits: [Edit] = []
        if Self.element(named: development, in: products) == nil {
            guard let product = try Self.element(named: development, in: template.array("products", of: templatePackage)) else {
                throw template.missing("product '\(development)'")
            }
            edits += insertion(of: [template.text(of: product)], into: products, after: products.elements.last)
        }
        if Self.element(named: support, in: targets) == nil {
            guard let target = try Self.element(named: support, in: template.array("targets", of: templatePackage)) else {
                throw template.missing("target '\(support)'")
            }
            try checkDeclarations(usedBy: target, of: template)
            try checkProducts(usedBy: target)
            edits += try packageInsertion(for: target, into: package, from: template, templatePackage)
            edits += insertion(of: [template.text(of: target)], into: targets, after: gameTarget)
        }
        // From the end, so an edit does not move the offset of the ones before it; of two edits at one offset the later one goes in first.
        var edited = source
        for edit in edits.enumerated().sorted(by: { ($0.element.offset, $0.offset) > ($1.element.offset, $1.offset) }).map(\.element) {
            let start = edited.utf8.index(edited.utf8.startIndex, offsetBy: edit.offset)
            edited.replaceSubrange(start..<edited.utf8.index(start, offsetBy: edit.length), with: edit.text)
        }
        return edited
    }

    /// Replaces `length` UTF-8 bytes of the source at `offset` with `text`; a length of 0 inserts.
    private struct Edit {
        let offset: Int
        let length: Int
        let text: String

        init(offset: Int, length: Int = 0, text: String) {
            self.offset = offset
            self.length = length
            self.text = text
        }
    }

    /// The edits that put `texts` as new elements of `array`: after `element` when there is one, else between the brackets.
    ///
    /// A comma goes right after the old element and the new elements after whatever else is on its line (a comment stays with its element).
    private func insertion(of texts: [String], into array: ArrayExprSyntax, after element: ArrayElementSyntax?) -> [Edit] {
        let text = texts.joined(separator: ",\n")
        guard let element else {
            let outer = lineIndent(at: array.leftSquare.positionAfterSkippingLeadingTrivia.utf8Offset)
            let inner = outer + "    "
            // Whatever lies between the brackets (spaces) is replaced, so `[]` and `[ ]` give the same result.
            let start = array.leftSquare.endPositionBeforeTrailingTrivia.utf8Offset
            let end = array.rightSquare.positionAfterSkippingLeadingTrivia.utf8Offset
            return [Edit(offset: start, length: end - start, text: "\n" + Self.indented(text, by: inner) + "\n" + outer)]
        }
        // An element on its own line sets the indent; in a single-line array the new one goes on the next line, one level in from the line.
        let leading = element.leadingTrivia.description
        let indent = leading.contains("\n")
            ? String(leading.reversed().prefix { $0 == " " || $0 == "\t" }.reversed())
            : lineIndent(at: element.positionAfterSkippingLeadingTrivia.utf8Offset) + "    "
        let body = Self.indented(text, by: indent)
        if element.trailingComma == nil {
            return [Edit(offset: element.endPositionBeforeTrailingTrivia.utf8Offset, text: ","), Edit(offset: element.endPosition.utf8Offset, text: "\n\(body)")]
        }
        return [Edit(offset: element.endPosition.utf8Offset, text: "\n\(body),")]
    }

    /// `text` with `indent` in front of each of its lines.
    private static func indented(_ text: String, by indent: String) -> String {
        indent + text.split(separator: "\n", omittingEmptySubsequences: false).joined(separator: "\n\(indent)")
    }

    /// The spaces and tabs the source line at UTF-8 `offset` starts with.
    private func lineIndent(at offset: Int) -> String {
        let before = source[..<source.utf8.index(source.utf8.startIndex, offsetBy: offset)]
        guard let line = before.split(separator: "\n", omittingEmptySubsequences: false).last else {
            return ""
        }
        return String(line.prefix { $0 == " " || $0 == "\t" })
    }

    /// The source of `element`, with its further lines indented relative to its first one.
    private func text(of element: ArrayElementSyntax) -> String {
        let indent = lineIndent(at: element.positionAfterSkippingLeadingTrivia.utf8Offset)
        return element.expression.trimmedDescription.replacing("\n" + indent, with: "\n")
    }

    /// Throws when `target` uses a variable or function that `template` declares and this manifest does not: the copy would not compile.
    private func checkDeclarations(usedBy target: ArrayElementSyntax, of template: EditorSupportManifest) throws {
        let own = DeclarationFinder.names(in: Parser.parse(source: source))
        let used = DeclarationFinder.names(in: Parser.parse(source: template.source))
            .intersection(target.tokens(viewMode: .sourceAccurate).map(\.text))
        if let name = used.subtracting(own).min() {
            throw missing("declaration of \(name)")
        }
    }

    /// Throws when this manifest takes a product or plugin that `target` uses from another package: the game would get it twice.
    private func checkProducts(usedBy target: ArrayElementSyntax) throws {
        let own = CallFinder.calls(in: Parser.parse(source: source)).compactMap(PackageProduct.init)
        for product in CallFinder.calls(in: target).compactMap(PackageProduct.init) {
            if let other = own.first(where: { $0.name == product.name && $0.package.lowercased() != product.package.lowercased() }) {
                throw missing("product '\(product.name)' from the package '\(product.package)', it takes it from '\(other.package)'")
            }
        }
    }

    /// The edits that list the packages `target` uses and `package` does not list, as the template lists them.
    private func packageInsertion(
        for target: ArrayElementSyntax,
        into package: FunctionCallExprSyntax,
        from template: EditorSupportManifest,
        _ templatePackage: FunctionCallExprSyntax
    ) throws -> [Edit] {
        let used = Set(CallFinder.calls(in: target).compactMap(PackageProduct.init).map { $0.package.lowercased() })
        let dependencies = try array("dependencies", of: package)
        let unlisted = used.subtracting(dependencies.elements.compactMap(Self.packageName))
        guard !unlisted.isEmpty else { return [] }
        let templateDependencies = try template.array("dependencies", of: templatePackage)
        let added = templateDependencies.elements.filter { dependency in
            guard let name = Self.packageName(dependency) else { return false }
            return unlisted.contains(name)
        }
        if let name = unlisted.subtracting(added.compactMap(Self.packageName)).min() {
            throw template.missing("package '\(name)'")
        }
        return insertion(of: added.map(template.text), into: dependencies, after: dependencies.elements.last)
    }

    /// The name targets use for a listed package, in lower case because SwiftPM ignores the case: its `name:`, else the last part of its
    /// path or URL.
    private static func packageName(_ dependency: ArrayElementSyntax) -> String? {
        guard let call = dependency.expression.as(FunctionCallExprSyntax.self) else { return nil }
        if let name = string(labeled: "name", in: call) {
            return name.lowercased()
        }
        let location = ["path", "url"].lazy.compactMap { string(labeled: $0, in: call) }.first
        guard let name = location?.split(separator: "/").last?.lowercased() else { return nil }
        return name.hasSuffix(".git") ? String(name.dropLast(".git".count)) : name
    }

    /// The `Package(...)` call.
    private func packageDeclaration() throws -> FunctionCallExprSyntax {
        guard let package = CallFinder.calls(in: Parser.parse(source: source)).first(where: { $0.calledExpression.trimmedDescription == "Package" }) else {
            throw missing("Package(...) declaration")
        }
        return package
    }

    private func array(_ label: String, of package: FunctionCallExprSyntax) throws -> ArrayExprSyntax {
        guard let array = package.array(labeled: label) else {
            throw missing("\(label) array of Package(...)")
        }
        return array
    }

    private static func element(named name: String, in array: ArrayExprSyntax) -> ArrayElementSyntax? {
        array.elements.first { $0.expression.as(FunctionCallExprSyntax.self).flatMap { string(labeled: "name", in: $0) } == name }
    }

    private func missing(_ part: String) -> EditorSupportManifestError {
        .missing(part: part, path: path)
    }

    fileprivate static func string(labeled label: String, in call: FunctionCallExprSyntax) -> String? {
        call.arguments.first { $0.label?.text == label }?.expression.as(StringLiteralExprSyntax.self)?.representedLiteralValue
    }
}

extension FunctionCallExprSyntax {
    fileprivate func array(labeled label: String) -> ArrayExprSyntax? {
        arguments.first { $0.label?.text == label }?.expression.as(ArrayExprSyntax.self)
    }
}

/// A `.product(name:package:)` or `.plugin(name:package:)` of a target.
private struct PackageProduct {
    let name: String
    let package: String

    init?(_ call: FunctionCallExprSyntax) {
        guard let name = EditorSupportManifest.string(labeled: "name", in: call),
              let package = EditorSupportManifest.string(labeled: "package", in: call)
        else { return nil }
        self.name = name
        self.package = package
    }
}

/// Collects every call expression below the node it walks, outermost first.
private final class CallFinder: SyntaxVisitor {
    private var calls: [FunctionCallExprSyntax] = []

    static func calls(in node: some SyntaxProtocol) -> [FunctionCallExprSyntax] {
        let finder = CallFinder(viewMode: .sourceAccurate)
        finder.walk(node)
        return finder.calls
    }

    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        calls.append(node)
        return .visitChildren
    }
}

/// Collects the names of the variables and functions a manifest declares outside of functions.
private final class DeclarationFinder: SyntaxVisitor {
    private var names: Set<String> = []

    static func names(in node: some SyntaxProtocol) -> Set<String> {
        let finder = DeclarationFinder(viewMode: .sourceAccurate)
        finder.walk(node)
        return finder.names
    }

    override func visit(_ node: IdentifierPatternSyntax) -> SyntaxVisitorContinueKind {
        names.insert(node.identifier.text)
        return .skipChildren
    }

    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        names.insert(node.name.text)
        return .skipChildren
    }

    override func visit(_: ClosureExprSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }
}
