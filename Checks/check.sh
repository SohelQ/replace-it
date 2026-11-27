#!/bin/bash
# Compiles the model + formatting logic out of the app target and runs assertions.
# No simulator or Xcode UI needed: ./Checks/check.sh
set -euo pipefail
cd "$(dirname "$0")"

OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT

swiftc -O \
  ../ReplaceIt/Models/TrackedItem.swift \
  ../ReplaceIt/Models/CarSeatFit.swift \
  ../ReplaceIt/Support/Formatting.swift \
  main.swift \
  -o "$OUT/model-checks"

"$OUT/model-checks"
