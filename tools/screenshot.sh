#!/usr/bin/env bash
# Renders every screen listed in tools/screenshot.gd to build/screens/. Needs xvfb.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
mkdir -p build && touch build/.gdignore
rm -rf build/screens && mkdir build/screens
"$GODOT" --headless --path . --import > build/import.log 2>&1 || { cat build/import.log; exit 1; }
# A script error would otherwise leave Godot open for ever.
timeout 120 xvfb-run -a -s "-screen 0 720x1560x24" "$GODOT" --path . --audio-driver Dummy \
  --rendering-method gl_compatibility --resolution 720x1560 --fixed-fps 60 \
  -s res://tools/screenshot.gd 2>&1 | tee build/screens.log
if grep -qE "SCRIPT ERROR|Parse Error|Failed to load" build/screens.log; then
  echo "Godot reported errors"
  exit 1
fi
