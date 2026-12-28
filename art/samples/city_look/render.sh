#!/usr/bin/env bash
# Renders the city look sample to build/city_look/.
set -euo pipefail
source "$(dirname "$0")/../../../tools/env.sh"
cd "$ROOT"
mkdir -p build/city_look && touch build/.gdignore
timeout 90 xvfb-run -a -s "-screen 0 1080x1920x24" "$GODOT" --path . --audio-driver Dummy \
  --rendering-method gl_compatibility --resolution 1080x1920 --fixed-fps 30 \
  -s res://art/samples/city_look/render.gd
