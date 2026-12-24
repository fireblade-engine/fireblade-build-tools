import ArgumentParser
import Foundation

/// Copies the editor support target and its development product from the manifest of a new game to the manifest of an older one.
///
/// A manifest that already has them stays as it is. One that does not look like the manifest `fireforge game new` writes is left
/// untouched: the command names the missing part on standard error and exits non-zero.
struct AddEditorSupportCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "add-editor-support",
        abstract: "Adds the editor support target to a game's Package.swift."
    )

    @Option(help: "The game's Package.swift.")
    var manifest: String

    @Option(help: "The name of the game target; the new target is named <game>EditorSupport.")
    var game: String

    @Option(help: "The Package.swift of a new game with the same name: what is missing is copied from it.")
    var template: String

    func run() throws {
        let source = try String(contentsOfFile: manifest, encoding: .utf8)
        let edited = try EditorSupportManifest(source: source, path: manifest).addingEditorSupport(
            toGame: game,
            from: EditorSupportManifest(source: String(contentsOfFile: template, encoding: .utf8), path: template)
        )
        if edited != source {
            try edited.write(toFile: manifest, atomically: true, encoding: .utf8)
        }
    }
}
