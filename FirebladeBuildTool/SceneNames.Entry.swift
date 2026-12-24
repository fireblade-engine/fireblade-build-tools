extension SceneNames {
    /// A scene or a folder with its name.
    enum Entry {
        case scene(MemberName, path: String)
        case folder(MemberName, [Entry])

        /// Writes the declaration of the scene, or of the folder and everything in it, line by line.
        func write(to source: inout String, indent: String) {
            switch self {
            case let .scene(name, path):
                // The debug description of a text is its literal in Swift, with quotation marks and control characters escaped.
                source += "\(indent)static var \(name.declaration): SceneDescriptor { .file(RelativePath(checkedByCompiler: \(path.debugDescription))) }\n"
            case let .folder(name, entries):
                // Not the bare name: a folder called `String` would hide the type `String` in the generated code.
                let type = name.text.prefix(1).uppercased() + name.text.dropFirst() + "Folder"
                source += "\(indent)static var \(name.declaration): \(type).Type { \(type).self }\n"
                source += "\(indent)enum \(type) {\n"
                for entry in entries {
                    entry.write(to: &source, indent: indent + "    ")
                }
                source += "\(indent)}\n"
            }
        }
    }
}
