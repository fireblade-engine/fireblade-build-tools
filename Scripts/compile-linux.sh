#!/usr/bin/env bash
# Builds the tools for Linux x86_64 with the static Swift stdlib, so they run without a matching Swift runtime.
set -euo pipefail
triple=x86_64-unknown-linux-gnu
for name in FirebladeComponentTool FirebladeEditorSupportTool; do
  out="build/${name}_Linux/$triple"
  swift build -c release --static-swift-stdlib --product "$name" -Xswiftc -warnings-as-errors
  mkdir -p "$out"
  cp "$(swift build -c release --static-swift-stdlib --show-bin-path)/$name" "$out/$name"
  strip "$out/$name"
done
