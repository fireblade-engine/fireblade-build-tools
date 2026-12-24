import ToolSupport

extension SceneNames {
    /// Gives each scene and folder its name and collects what is wrong with them.
    struct Builder {
        /// Names that a scene or folder directly in the scene folder cannot have.
        let reserved: Set<String>
        private(set) var diagnostics: [SourceDiagnostic] = []

        private static let fileExtension = ".frbscn"

        /// The scenes and folders below the scene folder, sorted by their file names.
        mutating func entries(of sceneFiles: [String]) -> [Entry] {
            var files: [[Substring]] = []
            for file in sceneFiles {
                let components = file.split(separator: "/")
                if components.count < 2 || !file.hasSuffix(Self.fileExtension) {
                    report(file, "is not the path of a scene file such as 'Scenes/Menu\(Self.fileExtension)'")
                } else if file.contains(where: { $0 == ":" || $0 == "\\" || $0 == "\0" }) {
                    report(file, "holds a character that not every platform allows in a path; rename it")
                } else {
                    files.append(components)
                }
            }
            return entries(of: files, depth: 1)
        }

        /// The scenes and folders that `files` have at `depth`; the scene folder itself is at depth 0.
        private mutating func entries(of files: [[Substring]], depth: Int) -> [Entry] {
            var entries: [Entry] = []
            var owners: [MemberName: String] = [:]
            for (component, files) in Dictionary(grouping: files, by: { $0[depth] }).sorted(by: { $0.key < $1.key }) {
                for scene in files where scene.count == depth + 1 {
                    let path = scene.joined(separator: "/")
                    if let name = name(component.dropLast(Self.fileExtension.count), of: path, depth: depth, owners: &owners) {
                        entries.append(.scene(name, path: path))
                    }
                }
                let nested = files.filter { $0.count > depth + 1 }
                if let folder = nested.first?.prefix(depth + 1).joined(separator: "/"),
                   let name = name(component, of: folder, depth: depth, owners: &owners) {
                    entries.append(.folder(name, self.entries(of: nested, depth: depth + 1)))
                }
            }
            return entries
        }

        /// The name of the scene or folder at `path`; `nil` after reporting why it cannot have one.
        private mutating func name(_ fileName: Substring, of path: String, depth: Int, owners: inout [MemberName: String]) -> MemberName? {
            let name: MemberName
            do {
                name = try MemberName(fileName: fileName)
            } catch {
                report(path, "has no name in code: \(error); rename it")
                return nil
            }
            guard depth > 1 || !reserved.contains(name.text) else {
                report(path, "gets the name '\(name.text)' in code, which SceneDescriptor uses already; rename it")
                return nil
            }
            if let owner = owners.updateValue(path, forKey: name) {
                diagnostics.append(SourceDiagnostic(
                    file: path, line: 1, column: 1, message: "'\(owner)' and '\(path)' both get the name '\(name.text)' in code; rename one of them"
                ))
                return nil
            }
            return name
        }

        private mutating func report(_ path: String, _ problem: String) {
            // SwiftPM shows an error only with a line and a column.
            diagnostics.append(SourceDiagnostic(file: path, line: 1, column: 1, message: "'\(path)' \(problem)"))
        }
    }
}
