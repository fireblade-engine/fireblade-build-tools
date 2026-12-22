import Foundation

extension EditorSupportSourceFile {
    /// The files at `paths`, followed by those listed in the file `list`, one path per line.
    static func read(_ paths: [String], listedIn list: String?) throws -> [EditorSupportSourceFile] {
        var all = paths
        if let list {
            all += try String(contentsOfFile: list, encoding: .utf8).split(whereSeparator: \.isNewline).map(String.init)
        }
        return try all.map { try EditorSupportSourceFile(path: $0, text: String(contentsOfFile: $0, encoding: .utf8)) }
    }
}
