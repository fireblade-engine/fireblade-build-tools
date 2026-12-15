#!/usr/bin/env bash
# Builds the tool for macOS arm64 at the platform floor; an executable has no include/, so it assembles as an executable artifact.
set -euo pipefail
name=FirebladeEditorSupportTool; out=build/${name}_Apple
# Triples and floors come from shared-actions (platforms.json); the build action sets FRB_SHARED_ACTIONS.
while read -r triple target _sdk _floor; do
  [ "$triple" = arm64-apple-macosx ] || continue
  swift build -c release --product "$name" --triple "$target" -Xswiftc -warnings-as-errors
  mkdir -p "$out/$triple"
  cp "$(swift build -c release --triple "$target" --show-bin-path)/$name" "$out/$triple/$name"
  strip -x "$out/$triple/$name"
done < <(bash "${FRB_SHARED_ACTIONS:?set FRB_SHARED_ACTIONS to a shared-actions checkout}/scripts/platforms.sh" apple-triples)
