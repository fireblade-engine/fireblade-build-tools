import SwiftParser
import SwiftSyntax

/// The `Package.swift` of a game, edited in place as text so that everything the author wrote stays as written.
struct EditorSupportManifest {
    let source: String
    let path: String

    /// Returns the manifest with the `<game>EditorSupport` target, the `<game>Development` product and the editor support plugin added,
    /// each only when missing; a manifest that has them comes back unchanged.
    ///
    /// The new target copies the game target's settings and takes the plugin package from the game target's own `FirebladeGamePlugin`
    /// declaration. It depends on ImGui, which the editor support library exposes to the target: a manifest without the ImGui package gets
    /// it from the folder that holds the plugin package. A manifest of another shape throws `EditorSupportManifestError.missing` naming what
    /// was not found.
    func addingEditorSupport(toGame game: String) throws -> String {
        let tree = Parser.parse(source: source)
        let finder = CallFinder(viewMode: .sourceAccurate)
        finder.walk(tree)
        guard let package = finder.calls.first(where: { $0.calledExpression.trimmedDescription == "Package" }) else {
            throw missing("Package(...) declaration")
        }
        guard let products = package.array(labeled: "products") else {
            throw missing("the products array of Package(...)")
        }
        guard let targets = package.array(labeled: "targets") else {
            throw missing("the targets array of Package(...)")
        }
        guard let gameTarget = targets.elements.first(where: { Self.name(of: $0.expression) == game }) else {
            throw missing("target '\(game)'")
        }
        let support = "\(game)EditorSupport"
        var edits: [Edit] = []
        if !products.elements.contains(where: { Self.name(of: $0.expression) == "\(game)Development" }) {
            edits += insertion(of: #".library(name: "\#(game)Development", type: .dynamic, targets: ["\#(game)", "\#(support)"])"#, into: products, after: products.elements.last)
        }
        if !targets.elements.contains(where: { Self.name(of: $0.expression) == support }) {
            let pluginPackage = try pluginPackage(of: gameTarget, game: game)
            let imGuiPackage: String
            if let listed = Self.imGuiPackage(in: finder.calls) {
                imGuiPackage = listed
            } else {
                imGuiPackage = Self.imGui
                edits += try imGuiDependency(in: package, nextTo: pluginPackage)
            }
            let target = supportTarget(game: game, pluginPackage: pluginPackage, imGuiPackage: imGuiPackage)
            edits += insertion(of: target, into: targets, after: gameTarget)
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

    /// The edits that put `text` as a new element of `array`: after `element` when there is one, else between the brackets.
    ///
    /// A comma goes right after the old element and the new element after whatever else is on its line (a comment stays with its element).
    private func insertion(of text: String, into array: ArrayExprSyntax, after element: ArrayElementSyntax?) -> [Edit] {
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

    /// The `package:` of the first `.product` or `.plugin` call among `calls` that names `name`.
    private static func package(ofProductOrPlugin name: String, in calls: [FunctionCallExprSyntax]) -> String? {
        calls.lazy
            .filter { string(labeled: "name", in: $0) == name }
            .compactMap { string(labeled: "package", in: $0) }
            .first
    }

    /// The name of the ImGui product, and of the package that provides it when the manifest does not say otherwise.
    private static let imGui = "ImGui"

    /// The package the manifest takes the ImGui product from: the one a target already names, else a listed package in a folder of that name.
    private static func imGuiPackage(in calls: [FunctionCallExprSyntax]) -> String? {
        if let named = package(ofProductOrPlugin: imGui, in: calls) {
            return named
        }
        return calls.contains { folder(ofPackage: $0)?.name == imGui } ? imGui : nil
    }

    /// The edits that list the ImGui package after the plugin package, from the same folder: the engine keeps its packages side by side.
    private func imGuiDependency(in package: FunctionCallExprSyntax, nextTo pluginPackage: String) throws -> [Edit] {
        guard let dependencies = package.array(labeled: "dependencies") else {
            throw missing("the dependencies array of Package(...)")
        }
        for element in dependencies.elements {
            guard let folder = element.expression.as(FunctionCallExprSyntax.self).flatMap(Self.folder(ofPackage:)), folder.name == pluginPackage else {
                continue
            }
            return insertion(of: #".package(path: "\#(folder.parent)\#(Self.imGui)")"#, into: dependencies, after: element)
        }
        throw missing("the path of the package '\(pluginPackage)'")
    }

    /// The folder of a package dependency given by path.
    private struct PackageFolder {
        /// Everything before the folder's name, with the trailing slash.
        let parent: String
        let name: String
    }

    private static func folder(ofPackage call: FunctionCallExprSyntax) -> PackageFolder? {
        guard let path = string(labeled: "path", in: call) else { return nil }
        guard let slash = path.lastIndex(of: "/") else { return PackageFolder(parent: "", name: path) }
        return PackageFolder(parent: String(path[...slash]), name: String(path[slash...].dropFirst()))
    }

    /// The package the game target takes its `FirebladeGamePlugin` from.
    private func pluginPackage(of gameTarget: ArrayElementSyntax, game: String) throws -> String {
        for flags in ["engineSwiftFlags", "engineLinkFlags"] where !source.contains("let \(flags)") && !source.contains("var \(flags)") {
            throw missing("the \(flags) declaration")
        }
        let calls = CallFinder(viewMode: .sourceAccurate)
        calls.walk(gameTarget)
        let pluginName = "FirebladeGamePlugin"
        guard let pluginPackage = Self.package(ofProductOrPlugin: pluginName, in: calls.calls) else {
            throw missing("the \(pluginName) plugin of target '\(game)'")
        }
        return pluginPackage
    }

    private func supportTarget(game: String, pluginPackage: String, imGuiPackage: String) -> String {
        """
        .target(
            name: "\(game)EditorSupport",
            dependencies: [
                "\(game)",
                .product(name: "\(Self.imGui)", package: "\(imGuiPackage)")
            ],
            swiftSettings: [.unsafeFlags(engineSwiftFlags)],
            linkerSettings: [.unsafeFlags(engineLinkFlags + ["-lFirebladeEditorSupport"])],
            plugins: [
                .plugin(name: "FirebladeEditorSupportPlugin", package: "\(pluginPackage)")
            ]
        )
        """
    }

    private func missing(_ part: String) -> EditorSupportManifestError {
        .missing(part: part, path: path)
    }

    /// The `name:` string of a call such as `.target(name: "Game", ...)`.
    private static func name(of expression: ExprSyntax) -> String? {
        expression.as(FunctionCallExprSyntax.self).flatMap { string(labeled: "name", in: $0) }
    }

    private static func string(labeled label: String, in call: FunctionCallExprSyntax) -> String? {
        call.arguments.first { $0.label?.text == label }?.expression.as(StringLiteralExprSyntax.self)?.representedLiteralValue
    }
}

extension FunctionCallExprSyntax {
    fileprivate func array(labeled label: String) -> ArrayExprSyntax? {
        arguments.first { $0.label?.text == label }?.expression.as(ArrayExprSyntax.self)
    }
}

/// Collects every call expression below the node it walks, outermost first.
private final class CallFinder: SyntaxVisitor {
    private(set) var calls: [FunctionCallExprSyntax] = []

    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        calls.append(node)
        return .visitChildren
    }
}
