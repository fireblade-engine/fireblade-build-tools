import ArgumentParser

/// The static property that holds the generated list, written `Type.property` on the command line.
struct ListDestination: Equatable {
    /// The type the generated code extends, qualified by the types around it.
    let type: String
    /// The name of the static property.
    let property: String
}

extension ListDestination: ExpressibleByArgument {
    /// The destination in `argument`; `nil` when it does not name both a type and a property.
    init?(argument: String) {
        let names = argument.split(separator: ".", omittingEmptySubsequences: false)
        guard names.count > 1, let property = names.last,
              names.allSatisfy({ !$0.isEmpty && $0.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" } })
        else {
            return nil
        }
        self.init(type: names.dropLast().joined(separator: "."), property: String(property))
    }
}
