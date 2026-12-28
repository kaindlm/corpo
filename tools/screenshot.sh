#!/usr/bin/env bash
# Saves build/screenshot.png of the main scene after a few taps. Needs xvfb.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
mkdir -p build && touch build/.gdignore
rm -f build/screenshot.png
xvfb-run -a -s "-screen 0 720x1280x24" "$GODOT" --path . --audio-driver Dummy \
  --rendering-method gl_compatibility --resolution 720x1280 -s res://tools/screenshot.gd
test -s build/screenshot.png
