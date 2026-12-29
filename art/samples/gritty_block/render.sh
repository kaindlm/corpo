#!/usr/bin/env bash
# Renders the gritty block sample to build/gritty/. Usage: render.sh pack|current|gritty [options]
set -euo pipefail
source "$(dirname "$0")/../../../tools/env.sh"
cd "$ROOT"
mkdir -p build/gritty && touch build/.gdignore
script="$1"
shift
timeout "${LIMIT:-60}" xvfb-run -a -s "-screen 0 1080x1440x24" "$GODOT" --path . \
  --audio-driver Dummy --rendering-method gl_compatibility --resolution 1080x1440 \
  --fixed-fps 30 -s "res://art/samples/gritty_block/$script.gd" -- "$@"
