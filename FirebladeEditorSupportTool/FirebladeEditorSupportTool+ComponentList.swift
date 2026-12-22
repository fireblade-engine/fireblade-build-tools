import ArgumentParser
import ToolSupport

extension FirebladeEditorSupportTool {
    /// Writes the list of every `@Component` of a game target as an extension of the game type, so that the engine can
    /// register them before it loads a scene.
    ///
    /// Problems print to standard error as `<file>:<line>:<column>: error: <message>` and the command exits non-zero
    /// without writing the file.
    struct ComponentListCommand: ParsableCommand {
        static let configuration = CommandConfiguration(commandName: "component-list", abstract: "Writes the component list of a game.")

        @Option(name: .customLong("game-source"), help: "A Swift source file of the game target. Repeat for every file.")
        var gameSources: [String] = []

        @Option(name: .customLong("game-source-list"), help: "A file listing Swift source files of the game target, one path per line.")
        var gameSourceList: String?

        @Option(help: "The Swift file to write.")
        var output: String

        func run() throws {
            let sources = try SwiftSourceFile.read(gameSources, listedIn: gameSourceList)
            do {
                try ComponentList(sources: sources).generatedSource.write(toFile: output, atomically: true, encoding: .utf8)
            } catch let failure as SourceDiagnostics {
                try failure.writeToStandardError()
                throw ExitCode.failure
            }
        }
    }
}
