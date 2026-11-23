import ArgumentParser

/// Reads a game's sources and its editor support sources and writes the editor descriptions (`EditorComposite`
/// conformances with typed hints and doc comments) that the editor support target compiles.
@main
struct FirebladeEditorSupportTool: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "FirebladeEditorSupportTool",
        abstract: "Generates editor descriptions for game components and composites.",
        subcommands: [Generate.self, AddEditorSupportCommand.self]
    )
}
