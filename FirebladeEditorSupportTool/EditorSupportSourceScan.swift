import SwiftParser
import SwiftSyntax

/// One Swift source file handed to the scan.
struct EditorSupportSourceFile {
    let path: String
    let text: String
}

/// What the tool reads from a game: its type declarations (with stored properties, doc comments and `@Hint`
/// arguments) and the empty `EditorRepresentable` conformances written in the editor support sources.
///
/// The scan is purely syntactic. It copies expressions as written and never resolves types, so the generated code
/// lets the compiler infer them; the only resolution is a conformance's type name to a declaration of the game.
struct EditorSupportSourceScan {
    /// Every struct, class and enum declared in the game sources, nested ones included, by source order.
    let declarations: [Declaration]

    /// Every empty `extension X: EditorRepresentable {}` in the editor support sources. A conformance with members is
    /// hand-written and left to its author.
    let conformances: [Conformance]

    /// Every struct, class and enum declared in the editor support sources, where custom widgets live.
    let editorSupportDeclarations: [Declaration]

    init(gameSources: [EditorSupportSourceFile], editorSupportSources: [EditorSupportSourceFile]) {
        let declarations = Self.collect(gameSources)
        self.declarations = declarations
        let editorSupport = editorSupportSources.map(EditorSupportDeclarationCollector.collect)
        editorSupportDeclarations = Self.declarations(of: editorSupport)
        conformances = editorSupport.flatMap(\.conformances).map { conformance in
            Conformance(
                typeName: conformance.typeName,
                declaration: declarations.first { $0.name == conformance.typeName },
                location: conformance.location
            )
        }
    }
}

extension EditorSupportSourceScan {
    /// The declarations of `files`, each with the initializers that extensions in any of the files add to it.
    private static func collect(_ files: [EditorSupportSourceFile]) -> [Declaration] {
        declarations(of: files.map(EditorSupportDeclarationCollector.collect))
    }

    /// The declarations of already parsed files, each with the initializers that extensions in any of the files add to it.
    private static func declarations(of collected: [EditorSupportDeclarationCollector]) -> [Declaration] {
        let extensionInitializers = collected.flatMap(\.extensionInitializers)
        return collected.flatMap(\.declarations).map { declaration in
            declaration.adding(extensionInitializers.filter { $0.typeName == declaration.name }.map(\.initializer))
        }
    }
}

extension EditorSupportSourceScan {
    /// A position in a source file; lines and columns count from 1.
    struct Location: Equatable {
        let file: String
        let line: Int
        let column: Int
    }

    /// The kinds of type declaration the scan records.
    enum Kind: Equatable {
        case `struct`
        case `class`
        case `enum`
    }

    /// A type declaration of the game.
    struct Declaration: Equatable {
        let kind: Kind
        /// Qualified by the types and extensions around the declaration (`Outer.Inner`), as generated code must spell it.
        let name: String
        /// Position of the type's name.
        let location: Location
        /// Declared `public` or `open`.
        let isPublic: Bool
        /// Annotated with `@Component`.
        let isComponent: Bool
        let documentation: String?
        /// The types in the declaration's inheritance clause, by last component (`FirebladeECS.DefaultInitializable` is `DefaultInitializable`).
        let inheritedTypes: [String]
        /// An enumeration with a case that carries values.
        let hasAssociatedValues: Bool
        let initializers: [Initializer]
        let properties: [Property]
    }

    /// An initializer written in the type's body or in an extension of it.
    struct Initializer: Equatable {
        /// Argument labels in order; `_` for an unlabeled parameter.
        let labels: [String]
        /// Declared `init?`, which cannot build the non-optional value the editor needs.
        let isFailable: Bool
        /// Declared `public`, `open` or `package`, so generated code in another module can call it.
        let isAccessible: Bool
        /// Declared `private` or `fileprivate`, so code in another file of the same module cannot call it.
        let isPrivate: Bool
        /// Declared `throws` or `async`, so a plain call `Name()` does not compile.
        let isThrowingOrAsync: Bool
        /// Every parameter has a default value (or is variadic), so `Name()` calls it; true for `init()` too.
        let hasOnlyDefaultedParameters: Bool
        /// Declared in an extension, so it does not suppress the synthesized initializer.
        let isInExtension: Bool
    }

    /// A stored property of a type declaration; computed and static properties are not recorded.
    struct Property: Equatable {
        let name: String
        /// The annotation as written, nil when the type is inferred from the initial value.
        let typeText: String?
        /// The initial value as written, nil when the declaration gives none.
        let initialValueText: String?
        /// A `var`, so a value of the type can be assigned to it.
        let isWritable: Bool
        let documentation: String?
        /// Position of the property's name.
        let location: Location
        /// The arguments of every `@Hint` on the property, in order and as written.
        let hintArguments: [HintArgument]
    }

    /// One argument of `@Hint`, such as `.range(0...10)`.
    struct HintArgument: Equatable {
        let text: String
        let line: Int
        let column: Int
    }

    /// An empty `EditorRepresentable` conformance of the editor support target.
    struct Conformance: Equatable {
        let typeName: String
        /// The game declaration of that name; nil for any other type (`Int`, an engine type).
        let declaration: Declaration?
        /// Position of the extended type's name.
        let location: Location
    }
}

extension EditorSupportSourceScan.Property {
    /// The declaration gives an initial value, so a draft may leave the property unset.
    var hasInitialValue: Bool {
        initialValueText != nil
    }
}
