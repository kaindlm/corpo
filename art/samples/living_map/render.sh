#!/usr/bin/env bash
# Renders the sample pictures to build/living/. Name one or more of map, goods, unrest and war
# to render only those.
set -euo pipefail
source "$(dirname "$0")/../../../tools/env.sh"
cd "$ROOT"
mkdir -p build/living && touch build/.gdignore
timeout 170 xvfb-run -a -s "-screen 0 2340x1080x24" "$GODOT" --path . --audio-driver Dummy \
  --rendering-method gl_compatibility --resolution 2340x1080 --fixed-fps 60 \
  -s "res://art/samples/living_map/sample.gd" -- "$@"
