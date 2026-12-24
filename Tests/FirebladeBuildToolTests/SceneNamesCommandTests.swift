import ArgumentParser
import Foundation
import Testing

@testable import FirebladeBuildTool

@Suite struct SceneNamesCommandTests {
    /// Runs the command on `sceneFiles` and returns the file it wrote, `nil` when there is none.
    private func output(for sceneFiles: [String]) throws -> String? {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("SceneNames \(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer {
            #expect(throws: Never.self) { try FileManager.default.removeItem(at: folder) }
        }
        let list = folder.appendingPathComponent("scenes.txt")
        let output = folder.appendingPathComponent("SceneNames.swift")
        try sceneFiles.joined(separator: "\n").write(to: list, atomically: true, encoding: .utf8)

        let command = try SceneNamesCommand.parse(["--scene-list", list.path, "--reserved", "file", "--reserved", "none", "--output", output.path])
        do {
            try command.run()
        } catch let code as ExitCode {
            #expect(code == .failure)
        }
        return FileManager.default.fileExists(atPath: output.path) ? try String(contentsOf: output, encoding: .utf8) : nil
    }

    @Test func writesTheNamesOfTheListedScenes() throws {
        let scenes = ["Scenes/Menu.frbscn", "Scenes/Levels/One.frbscn"]

        #expect(try output(for: scenes) == SceneNames(sceneFiles: scenes, reserved: []).generatedSource())
    }

    @Test func writesAFileWithoutNamesForAnEmptyList() throws {
        #expect(try output(for: [])?.contains("static var") == false)
    }

    @Test(arguments: ["Scenes/File.frbscn", "Scenes/None.frbscn", "Scenes/3.frbscn"])
    func writesNoFileAfterAProblem(sceneFile: String) throws {
        #expect(try output(for: ["Scenes/Menu.frbscn", sceneFile]) == nil)
    }
}
