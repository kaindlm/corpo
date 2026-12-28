# Shared settings for the scripts in tools/. Source this file, don't run it.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_VERSION="4.8-stable"
GODOT_DIR="${GODOT_DIR:-$HOME/.cache/corpo/godot-$GODOT_VERSION}"
GODOT="$GODOT_DIR/Godot_v${GODOT_VERSION}_linux.x86_64"
GODOT_URL="https://github.com/godotengine/godot-builds/releases/download/$GODOT_VERSION"
VENV="$ROOT/.venv"
