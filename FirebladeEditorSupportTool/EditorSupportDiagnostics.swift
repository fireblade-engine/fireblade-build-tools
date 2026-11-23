/// The diagnostics a run found; the tool prints them and exits non-zero.
struct EditorSupportDiagnostics: Error {
    let diagnostics: [EditorSupportDiagnostic]
}
