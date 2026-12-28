#!/usr/bin/env bash
# Runs every check that GitHub runs, apart from the Android build.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"

python3 tools/check_assets.py
"$VENV/bin/gdformat" --check game tests tools
"$VENV/bin/gdlint" game tests tools

mkdir -p build && touch build/.gdignore
"$GODOT" --headless --path . --import > build/import.log 2>&1 || { cat build/import.log; exit 1; }
"$GODOT" --headless --path . -s res://addons/gut/gut_cmdln.gd 2>&1 | tee build/tests.log
# Godot can exit with 0 after a script error, so check the output too.
if grep -hE "SCRIPT ERROR|Parse Error|Failed to load" build/import.log build/tests.log; then
  echo "Godot reported errors"
  exit 1
fi
grep -q "All tests passed" build/tests.log
