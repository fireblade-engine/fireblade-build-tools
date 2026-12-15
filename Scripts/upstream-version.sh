#!/usr/bin/env bash
# Prints MAJOR.MINOR.0 from the VERSION file; the blueprint adds revisions. Raise VERSION for a breaking change of the command line.
set -euo pipefail
echo "$(tr -d '[:space:]' < "$(dirname "${BASH_SOURCE[0]}")/../VERSION").0"
