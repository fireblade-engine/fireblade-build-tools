import Foundation

/// One Swift source file a tool reads.
package struct SwiftSourceFile {
    /// Where the file is, as diagnostics name it.
    package let path: String
    /// The content of the file.
    package let text: String

    package init(path: String, text: String) {
        self.path = path
        self.text = text
    }

    /// The files at `paths`, followed by those listed in the file `list`, one path per line.
    package static func read(_ paths: [String], listedIn list: String?) throws -> [SwiftSourceFile] {
        var all = paths
        if let list {
            all += try String(contentsOfFile: list, encoding: .utf8).split(whereSeparator: \.isNewline).map(String.init)
        }
        return try all.map { try SwiftSourceFile(path: $0, text: String(contentsOfFile: $0, encoding: .utf8)) }
    }
}
