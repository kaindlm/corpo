#!/usr/bin/env bash
# Renders the sample building to build/styles/. Usage: render.sh [frames a second for the scroll]
set -euo pipefail
source "$(dirname "$0")/../../../tools/env.sh"
cd "$ROOT"
mkdir -p build/styles && touch build/.gdignore
timeout 280 xvfb-run -a -s "-screen 0 1080x1920x24" "$GODOT" --path . --audio-driver Dummy \
  --rendering-method gl_compatibility --resolution 1080x1920 --fixed-fps 30 \
  -s res://art/samples/building_styles/render.gd -- "$@"
