extension EditorDescriptionEmitter {
    /// Everything that would make the description fail to compile or misdescribe the type, each at the game's declaration.
    func diagnostics(
        components: [EditorSupportSourceScan.Declaration],
        composites: [EditorSupportSourceScan.Declaration],
        editorSupportTypes: [EditorSupportSourceScan.Declaration]
    ) -> [EditorSupportDiagnostic] {
        components.flatMap { Self.diagnostics(of: $0, editorSupportTypes: editorSupportTypes) }
            + composites.flatMap { Self.compositeDiagnostics(of: $0, editorSupportTypes: editorSupportTypes) }
    }

    private static func compositeDiagnostics(of type: EditorSupportSourceScan.Declaration, editorSupportTypes: [EditorSupportSourceScan.Declaration]) -> [EditorSupportDiagnostic] {
        let suffix = "cannot be described by an empty EditorRepresentable conformance"
        switch type.kind {
        case .class:
            return [error(at: type.location, "'\(type.name)' is a class and \(suffix)")]
        case .enum where type.hasAssociatedValues:
            return [error(at: type.location, "'\(type.name)' is an enumeration with associated values and \(suffix)")]
        case .enum:
            return []
        case .struct:
            var result = diagnostics(of: type, editorSupportTypes: editorSupportTypes)
            if type.isPublic, type.construction == nil {
                result.append(error(at: type.location, "'\(type.name)' cannot be built by the editor: conform it to DefaultInitializable with only var properties, "
                        + "or give it a public or package initializer with the labels of its stored properties and no initial values"))
            }
            return result
        }
    }

    private static func diagnostics(of type: EditorSupportSourceScan.Declaration, editorSupportTypes: [EditorSupportSourceScan.Declaration]) -> [EditorSupportDiagnostic] {
        var result: [EditorSupportDiagnostic] = []
        if !type.isPublic {
            result.append(error(at: type.location, "'\(type.name)' must be public so the editor support target can describe it"))
        }
        for property in type.properties {
            result += hintDiagnostics(of: property, editorSupportTypes: editorSupportTypes)
        }
        return result
    }

    private static func hintDiagnostics(of property: EditorSupportSourceScan.Property, editorSupportTypes: [EditorSupportSourceScan.Declaration]) -> [EditorSupportDiagnostic] {
        var result: [EditorSupportDiagnostic] = []
        var seen: Set<String> = []
        for hint in property.hintArguments {
            let (name, arguments) = hint.call
            let place = EditorSupportSourceScan.Location(file: property.location.file, line: hint.line, column: hint.column)
            if !name.isEmpty, !seen.insert(name).inserted {
                result.append(error(at: place, "Hint '\(name)' is given more than once on '\(property.name)'"))
            }
            switch name {
            case "step":
                let isPositive = arguments.first.flatMap(EditorSupportNumberLiteral.init).flatMap { Double($0.text) }.map { $0 > 0 } == true
                if !isPositive {
                    result.append(error(at: place, "Hint 'step' of '\(property.name)' must be a positive number literal"))
                }
            case "range":
                if let argument = arguments.first, let message = unrepresentableBound(in: argument, of: property) {
                    result.append(error(at: place, "Hint 'range' of '\(property.name)': \(message)"))
                }
            case "widget":
                if let message = widgetProblem(of: hint, on: property.name, in: editorSupportTypes) {
                    result.append(error(at: place, message))
                }
            default:
                break
            }
        }
        return result
    }

    /// Why the widget a `widget` hint names cannot be built by the generated code, nil when it can.
    /// Only `public` stored properties are scanned, so a widget with a private property that has no initial value is left to the compiler.
    private static func widgetProblem(
        of hint: EditorSupportSourceScan.HintArgument,
        on property: String,
        in editorSupportTypes: [EditorSupportSourceScan.Declaration]
    ) -> String? {
        guard let name = hint.widgetTypeName else {
            return "Hint 'widget' of '\(property)' must name its widget type with a string literal"
        }
        guard let widget = editorSupportTypes.first(where: { $0.name == name }) else {
            return "Widget '\(name)' of '\(property)' is not declared in the editor support target"
        }
        guard widget.hasParameterlessInitializer else {
            return "Widget '\(name)' of '\(property)' needs an init() without arguments"
        }
        return nil
    }

    /// The type a property holds when it can be told from the source: its annotation, else `Double` for a float literal.
    private static func floatType(of property: EditorSupportSourceScan.Property) -> String? {
        if let type = property.typeText {
            return type
        }
        if let initial = property.initialValueText, EditorSupportNumberLiteral(initial)?.isFloat == true {
            return "Double"
        }
        return nil
    }

    /// Describes the first literal bound of `range` that is not finite in the property's floating-point type.
    /// Other types and bounds that are not plain literals are left to the compiler.
    private static func unrepresentableBound(in range: String, of property: EditorSupportSourceScan.Property) -> String? {
        guard let type = floatType(of: property), ["Float", "Float32", "Double", "Float64", "CGFloat"].contains(type) else {
            return nil
        }
        for bound in range.split(separator: "...", omittingEmptySubsequences: true) {
            guard let literal = EditorSupportNumberLiteral(bound.filter { $0 != " " }) else { continue }
            let isFinite = switch type {
            case "Float", "Float32": Float(literal.text)?.isFinite
            default: Double(literal.text)?.isFinite
            }
            if isFinite != true {
                return "the bound \(literal.text) is not finite as \(type)"
            }
        }
        return nil
    }

    private static func error(at location: EditorSupportSourceScan.Location, _ message: String) -> EditorSupportDiagnostic {
        EditorSupportDiagnostic(file: location.file, line: location.line, column: location.column, message: message)
    }
}
