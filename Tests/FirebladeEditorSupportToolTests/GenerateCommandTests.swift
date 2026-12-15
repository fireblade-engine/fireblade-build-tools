import Foundation
import SystemPackage
import Testing

@testable import FirebladeEditorSupportTool

// Redirecting file descriptor 2 is process-wide, so the tests of this suite run one after another.
@Suite(.serialized) struct GenerateCommandTests {
    @Test func diagnosticsReachStandardError() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let game = directory.appendingPathComponent("Game.swift")
        try "@Component\nstruct Mover {}".write(to: game, atomically: true, encoding: .utf8)
        let captured = directory.appendingPathComponent("stderr.txt")
        let target = try FileDescriptor.open(FilePath(captured.path), .writeOnly, options: [.create], permissions: .ownerReadWrite)
        let saved = try FileDescriptor.standardError.duplicate()
        _ = try target.duplicate(as: .standardError)

        var command = try FirebladeEditorSupportTool.Generate.parse([
            "--game-source", game.path, "--output", directory.appendingPathComponent("Out.swift").path
        ])
        var failure: Error?
        do { try command.run() } catch { failure = error }
        _ = try saved.duplicate(as: .standardError)
        try target.close()
        try saved.close()

        #expect(failure != nil)
        let text = try String(contentsOf: captured, encoding: .utf8)
        #expect(text.contains("Game.swift:"))
        #expect(text.contains("error:"))
        #expect(!FileManager.default.fileExists(atPath: directory.appendingPathComponent("Out.swift").path))
    }
}
