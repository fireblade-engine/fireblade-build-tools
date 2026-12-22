/// One build error a tool reports at a location in the sources it reads.
///
/// It renders in the form SwiftPM shows as an error at a source line, so a problem with a declaration appears there and
/// not in the generated file.
package struct SourceDiagnostic: Error, Equatable, CustomStringConvertible {
    package let file: String
    package let line: Int
    package let column: Int
    package let message: String

    package init(file: String, line: Int, column: Int, message: String) {
        self.file = file
        self.line = line
        self.column = column
        self.message = message
    }

    package var description: String {
        "\(file):\(line):\(column): error: \(message)"
    }
}
