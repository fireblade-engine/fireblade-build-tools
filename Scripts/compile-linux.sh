#!/usr/bin/env bash
# Builds the tool for Linux x86_64 with the static Swift stdlib, so it runs without a matching Swift runtime.
set -euo pipefail
name=FirebladeEditorSupportTool; out=build/${name}_Linux; triple=x86_64-unknown-linux-gnu
swift build -c release --static-swift-stdlib --product "$name" -Xswiftc -warnings-as-errors
mkdir -p "$out/$triple"
cp "$(swift build -c release --static-swift-stdlib --show-bin-path)/$name" "$out/$triple/$name"
strip "$out/$triple/$name"
