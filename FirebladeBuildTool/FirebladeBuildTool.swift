import ArgumentParser

/// The generators that run while the engine or a game is built, one command each.
@main
struct FirebladeBuildTool: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "FirebladeBuildTool",
        abstract: "Generates Swift code while the engine or a game is built.",
        subcommands: [ComponentListCommand.self, SceneNamesCommand.self]
    )
}
