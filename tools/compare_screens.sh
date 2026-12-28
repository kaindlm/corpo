#!/usr/bin/env bash
# Compares build/screens/ with the approved screens in tests/screens/.
# Changed screens are saved side by side in build/screen-changes/.
# Pass --accept to make the current screens the approved ones.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
mkdir -p tests/screens && touch tests/screens/.gdignore
rm -rf build/screen-changes && mkdir -p build/screen-changes
if [[ "${1:-}" == "--accept" ]]; then
  compgen -G "build/screens/*.png" > /dev/null || { echo "Run tools/screenshot.sh first"; exit 1; }
  rm -f tests/screens/*.png
  cp build/screens/*.png tests/screens/
  exit
fi
"$GODOT" --headless --path . -s res://tools/compare_screens.gd
