extension EditorSupportSourceScan {
    /// How the editor builds a new value of a composite from the values set in a draft.
    enum Construction: Equatable {
        /// `init()` through `DefaultInitializable`, then one assignment per present key path.
        case defaultInitializer
        /// One call of an accessible initializer whose argument labels are these, in order.
        case initializer(labels: [String])
    }
}

extension EditorSupportSourceScan.Declaration {
    /// The way to build a value of this type, or nil when there is none.
    ///
    /// `DefaultInitializable` with every stored property writable is preferred. Otherwise an accessible initializer
    /// whose labels are exactly the stored properties works, but only when no property has an initial value: a call
    /// of the initializer could not leave a key unset.
    var construction: EditorSupportSourceScan.Construction? {
        if inheritedTypes.contains("DefaultInitializable"), properties.allSatisfy(\.isWritable) {
            return .defaultInitializer
        }
        guard properties.allSatisfy({ !$0.hasInitialValue }) else { return nil }
        let names = Set(properties.map(\.name))
        return initializers
            .first { $0.isAccessible && !$0.isFailable && $0.labels.count == names.count && Set($0.labels) == names }
            .map { .initializer(labels: $0.labels) }
    }
}

extension EditorSupportSourceScan.Declaration {
    /// This declaration with `extra` added to its initializers.
    func adding(_ extra: [EditorSupportSourceScan.Initializer]) -> Self {
        .init(
            kind: kind, name: name, location: location, isPublic: isPublic, isComponent: isComponent, documentation: documentation,
            inheritedTypes: inheritedTypes, hasAssociatedValues: hasAssociatedValues, initializers: initializers + extra, properties: properties
        )
    }

    /// The generated code, which sits in the editor support target, can write `Name()`: an initializer callable without
    /// arguments (not failable, throwing, async or private; every parameter defaulted), or, when the body declares no
    /// initializer, a type whose stored properties all have initial values so Swift synthesizes one.
    var hasParameterlessInitializer: Bool {
        if !initializers.contains(where: { !$0.isInExtension }), kind != .enum, properties.allSatisfy(\.hasInitialValue) {
            return true
        }
        return initializers.contains { $0.hasOnlyDefaultedParameters && !$0.isFailable && !$0.isThrowingOrAsync && !$0.isPrivate }
    }
}
