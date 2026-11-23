/// One build error the tool reports at a location in the game's sources.
///
/// It renders in the form SwiftPM shows as an error at a source line, so a problem with a component or a hint
/// appears at the game's declaration and not in the generated file.
struct EditorSupportDiagnostic: Error, Equatable, CustomStringConvertible {
    let file: String
    let line: Int
    let column: Int
    let message: String

    var description: String {
        "\(file):\(line):\(column): error: \(message)"
    }
}
