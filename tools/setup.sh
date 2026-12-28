#!/usr/bin/env bash
# Installs Godot and the Python tools on Linux. Pass --art to add Blender.
set -euo pipefail
source "$(dirname "$0")/env.sh"

if [[ ! -x "$GODOT" ]]; then
  mkdir -p "$GODOT_DIR"
  curl -fsSL --retry 3 -o "$GODOT_DIR/godot.zip" "$GODOT_URL/$(basename "$GODOT").zip"
  unzip -qo "$GODOT_DIR/godot.zip" -d "$GODOT_DIR"
  rm "$GODOT_DIR/godot.zip"
fi

[[ -d "$VENV" ]] || python3 -m venv "$VENV"
"$VENV/bin/pip" install -q -r "$ROOT/tools/requirements.txt"
if [[ "${1:-}" == "--art" ]]; then
  # The bpy package needs Python 3.13.
  "$VENV/bin/pip" install -q -r "$ROOT/tools/requirements-art.txt"
fi
"$GODOT" --version
