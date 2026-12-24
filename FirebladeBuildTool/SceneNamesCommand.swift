import ArgumentParser
import Foundation
import ToolSupport

/// Writes a name for each scene file of a game as Swift code that is compiled into the game, so that the compiler
/// finds a scene that does not exist.
///
/// Problems print to standard error as `<file>:<line>:<column>: error: <message>`, the form SwiftPM shows, and the
/// program exits non-zero without writing the file.
struct SceneNamesCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "scene-names", abstract: "Writes a name for each scene file of a game."
    )

    @Option(help: "A file listing the scene files as the game saves them, such as Scenes/Levels/One.frbscn, one path per line.")
    var sceneList: String

    @Option(help: "A name that SceneDescriptor has already. Repeat the option for each name.")
    var reserved: [String]

    @Option(help: "The Swift file to write.")
    var output: String

    func run() throws {
        let sceneFiles = try String(contentsOfFile: sceneList, encoding: .utf8).split(whereSeparator: \.isNewline).map(String.init)
        do {
            let names = try SceneNames(sceneFiles: sceneFiles, reserved: Set(reserved))
            try names.generatedSource().write(toFile: output, atomically: true, encoding: .utf8)
        } catch let failure as SourceDiagnostics {
            try failure.writeToStandardError()
            throw ExitCode.failure
        }
    }
}
