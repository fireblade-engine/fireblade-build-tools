import ArgumentParser
import Foundation
import SystemPackage

extension FirebladeEditorSupportTool {
    /// Describes every `@Component` of the game sources and every type the editor support sources conform to
    /// `EditorRepresentable` with an empty extension, and writes the result to one Swift file.
    ///
    /// Problems print to standard error as `<file>:<line>:<column>: error: <message>`, the form SwiftPM shows at the
    /// game's line, and the command exits non-zero without writing the file.
    struct Generate: ParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Writes the editor descriptions of a game.")

        @Option(name: .customLong("game-source"), help: "A Swift source file of the game target. Repeat for every file.")
        var gameSources: [String] = []

        @Option(name: .customLong("editor-support-source"), help: "A Swift source file of the editor support target. Repeat for every file.")
        var editorSupportSources: [String] = []

        @Option(name: .customLong("game-source-list"), help: "A file listing Swift source files of the game target, one path per line.")
        var gameSourceList: String?

        @Option(
            name: .customLong("editor-support-source-list"),
            help: "A file listing Swift source files of the editor support target, one path per line."
        )
        var editorSupportSourceList: String?

        @Option(name: .customLong("import"), help: "A module the generated file imports. Repeat for every module.")
        var imports: [String] = []

        @Flag(help: "Write @retroactive on the conformances: the described types come from another package.")
        var retroactive = false

        @Option(help: "The Swift file to write.")
        var output: String

        func run() throws {
            let scan = try EditorSupportSourceScan(
                gameSources: Self.read(gameSources + Self.paths(listedIn: gameSourceList)),
                editorSupportSources: Self.read(editorSupportSources + Self.paths(listedIn: editorSupportSourceList))
            )
            do {
                let source = try EditorDescriptionEmitter(imports: imports, isRetroactive: retroactive).emit(
                    components: scan.declarations.filter(\.isComponent),
                    composites: scan.conformances.compactMap(\.declaration),
                    editorSupportTypes: scan.editorSupportDeclarations
                )
                try source.write(toFile: output, atomically: true, encoding: .utf8)
            } catch let failure as EditorSupportDiagnostics {
                for diagnostic in failure.diagnostics {
                    try FileDescriptor.standardError.writeAll(Array("\(diagnostic)\n".utf8))
                }
                throw ExitCode.failure
            }
        }

        private static func read(_ paths: [String]) throws -> [EditorSupportSourceFile] {
            try paths.map { try EditorSupportSourceFile(path: $0, text: String(contentsOfFile: $0, encoding: .utf8)) }
        }

        /// The paths in the list file `list`, one per line; none without a list.
        private static func paths(listedIn list: String?) throws -> [String] {
            guard let list else { return [] }
            return try String(contentsOfFile: list, encoding: .utf8)
                .split(whereSeparator: \.isNewline)
                .map(String.init)
        }
    }
}
