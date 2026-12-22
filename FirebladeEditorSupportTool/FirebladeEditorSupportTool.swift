import ArgumentParser

/// Reads a game's sources and its editor support sources and writes the editor descriptions (`EditorComposite`
/// conformances with typed hints and doc comments) that the editor support target compiles. Also writes the list of a
/// game's components that the game target compiles.
@main
struct FirebladeEditorSupportTool: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "FirebladeEditorSupportTool",
        abstract: "Generates editor descriptions and the component list of a game.",
        subcommands: [Generate.self, ComponentListCommand.self, AddEditorSupportCommand.self]
    )
}
