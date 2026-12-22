#!/usr/bin/env bash
# Builds the tools for macOS arm64 at the platform floor; an executable has no include/, so it assembles as an executable artifact.
set -euo pipefail
# Triples and floors come from shared-actions (platforms.json); the build action sets FRB_SHARED_ACTIONS.
while read -r triple target _sdk _floor; do
  [ "$triple" = arm64-apple-macosx ] || continue
  for name in FirebladeComponentTool FirebladeEditorSupportTool; do
    out="build/${name}_Apple/$triple"
    swift build -c release --product "$name" --triple "$target" -Xswiftc -warnings-as-errors
    mkdir -p "$out"
    cp "$(swift build -c release --triple "$target" --show-bin-path)/$name" "$out/$name"
    strip -x "$out/$name"
  done
done < <(bash "${FRB_SHARED_ACTIONS:?set FRB_SHARED_ACTIONS to a shared-actions checkout}/scripts/platforms.sh" apple-triples)
