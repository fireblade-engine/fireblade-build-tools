import SystemPackage

/// The diagnostics a run found; the tool prints them and exits non-zero.
struct EditorSupportDiagnostics: Error {
    let diagnostics: [EditorSupportDiagnostic]

    func writeToStandardError() throws {
        for diagnostic in diagnostics {
            try FileDescriptor.standardError.writeAll(Array("\(diagnostic)\n".utf8))
        }
    }
}
