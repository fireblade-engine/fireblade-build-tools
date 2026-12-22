import SystemPackage

/// The diagnostics a run found; the tool prints them and exits non-zero.
package struct SourceDiagnostics: Error {
    package let diagnostics: [SourceDiagnostic]

    package init(diagnostics: [SourceDiagnostic]) {
        self.diagnostics = diagnostics
    }

    /// Writes one line per diagnostic to standard error, where SwiftPM picks them up.
    package func writeToStandardError() throws {
        for diagnostic in diagnostics {
            try FileDescriptor.standardError.writeAll(Array("\(diagnostic)\n".utf8))
        }
    }
}
