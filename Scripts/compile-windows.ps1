# Builds the tool for Windows x86_64; it loads the Swift runtime DLLs from the toolchain.
$ErrorActionPreference = 'Stop'
$name = 'FirebladeEditorSupportTool'; $out = "build/${name}_Windows"; $triple = 'x86_64-unknown-windows-msvc'
swift build -c release --product $name -Xswiftc -warnings-as-errors
if ($LASTEXITCODE -ne 0) { throw 'swift build failed' }
$bin = (swift build -c release --show-bin-path | Select-Object -Last 1).Trim()
New-Item -ItemType Directory -Force -Path "$out/$triple" | Out-Null
Copy-Item "$bin/$name.exe" "$out/$triple/$name.exe"
