import ArgumentParser
import ToolSupport

/// Writes the list of every `@Component` type of one module as Swift code that is compiled into the same module, so
/// that the engine can register the types before it loads a scene.
///
/// Problems print to standard error as `<file>:<line>:<column>: error: <message>`, the form SwiftPM shows at the line,
/// and the program exits non-zero without writing the file.
@main
struct FirebladeComponentTool: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "FirebladeComponentTool", abstract: "Writes the list of the component types of a module."
    )

    @Option(help: "A file listing the Swift source files of the module, one path per line.")
    var sourceList: String

    @Option(name: .customLong("import"), help: "The module that declares RegistrableComponent, such as Fireblade.")
    var componentModule: String

    @Option(help: "The Swift file to write.")
    var output: String

    func run() throws {
        let sources = try SwiftSourceFile.read([], listedIn: sourceList)
        do {
            try ComponentList(sources: sources).generatedSource(importing: componentModule)
                .write(toFile: output, atomically: true, encoding: .utf8)
        } catch let failure as SourceDiagnostics {
            try failure.writeToStandardError()
            throw ExitCode.failure
        }
    }
}
