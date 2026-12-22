# Builds the tools for Windows x86_64; they load the Swift runtime DLLs from the toolchain.
$ErrorActionPreference = 'Stop'
$triple = 'x86_64-unknown-windows-msvc'
foreach ($name in 'FirebladeComponentTool', 'FirebladeEditorSupportTool') {
    $out = "build/${name}_Windows/$triple"
    swift build -c release --product $name -Xswiftc -warnings-as-errors
    if ($LASTEXITCODE -ne 0) { throw "swift build of $name failed" }
    $bin = (swift build -c release --show-bin-path | Select-Object -Last 1).Trim()
    New-Item -ItemType Directory -Force -Path $out | Out-Null
    Copy-Item "$bin/$name.exe" "$out/$name.exe"
}
