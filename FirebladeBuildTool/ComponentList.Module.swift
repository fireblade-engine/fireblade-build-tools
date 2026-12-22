import ToolSupport

extension ComponentList {
    /// What the sources of one module declare, as far as the list needs it.
    struct Module {
        /// The types marked `@Component`.
        let components: [ComponentListCollector.Declaration]
        /// The game types, in source order; a game has one.
        let games: [ComponentListCollector.Declaration]
        /// Why a type or extension hides what is declared inside it, by qualified name.
        private let problems: [String: String]

        init(sources: [SwiftSourceFile]) {
            let collected = sources.map(ComponentListCollector.collect)
            let declarations = collected.flatMap(\.declarations)
            components = declarations.filter(\.isComponent)
            games = declarations.filter(\.isGame).sorted { $0.precedes($1) }
            var problems: [String: String] = [:]
            for declaration in declarations + collected.flatMap(\.extensions) {
                if let problem = declaration.problem {
                    problems[declaration.name] = problem
                }
            }
            self.problems = problems
        }

        /// One diagnostic for each of `declarations` that code in another file of the module cannot name.
        func unnameable(_ declarations: [ComponentListCollector.Declaration]) -> [SourceDiagnostic] {
            declarations.compactMap { declaration in
                reason(declaration).map { declaration.diagnostic("'\(declaration.shortName)' cannot be provided: \($0)") }
            }
        }

        /// Why code in another file of the module cannot name `declaration`; `nil` when it can.
        private func reason(_ declaration: ComponentListCollector.Declaration) -> String? {
            if declaration.isLocal {
                return "it is declared in a function body"
            }
            let path = declaration.name.split(separator: ".")
            for length in 1 ..< max(path.count, 1) {
                let enclosing = path.prefix(length).joined(separator: ".")
                if let problem = problems[enclosing] {
                    return "it is inside '\(enclosing)', which is \(problem)"
                }
            }
            guard let problem = declaration.problem else {
                return nil
            }
            return problem == "generic" ? "it is generic" : "it is \(problem); make it internal"
        }
    }
}
