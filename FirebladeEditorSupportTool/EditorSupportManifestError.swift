/// A part of a game manifest that `add-editor-support` could not find.
enum EditorSupportManifestError: Error, Equatable, CustomStringConvertible {
    /// The manifest at `path` does not have the shape the command edits, so it is left untouched and the author adds the target by hand.
    case missing(part: String, path: String)

    var description: String {
        switch self {
        case let .missing(part, path):
            "\(path): error: cannot add the editor support target, the manifest has no \(part)"
        }
    }
}
