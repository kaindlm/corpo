#!/usr/bin/env bash
# Builds the game and the test apps into build/. Needs the Android SDK (ANDROID_HOME) and Java 17 (JAVA_HOME).
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
: "${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK}" "${JAVA_HOME:?Set JAVA_HOME to Java 17}"

templates="$HOME/.local/share/godot/export_templates/${GODOT_VERSION/-/.}"
if [[ ! -f "$templates/android_debug.apk" ]]; then
  mkdir -p "$templates"
  curl -fsSL --retry 3 -o "$GODOT_DIR/templates.tpz" "$GODOT_URL/Godot_v${GODOT_VERSION}_export_templates.tpz"
  unzip -qjo "$GODOT_DIR/templates.tpz" templates/android_debug.apk templates/version.txt -d "$templates"
  rm "$GODOT_DIR/templates.tpz"
fi

keystore="$HOME/.cache/corpo/debug.keystore"
if [[ ! -f "$keystore" ]]; then
  mkdir -p "$(dirname "$keystore")"
  "$JAVA_HOME/bin/keytool" -genkeypair -keyalg RSA -keysize 2048 -validity 10000 -alias androiddebugkey \
    -keystore "$keystore" -storepass android -keypass android -dname "CN=Android Debug,O=Android,C=US"
fi

settings="$HOME/.config/godot/editor_settings-4.8.tres"
if [[ ! -f "$settings" ]]; then
  mkdir -p "$(dirname "$settings")"
  cat > "$settings" <<CONFIG
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/debug_keystore = "$keystore"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
CONFIG
fi

mkdir -p build && touch build/.gdignore
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-debug Android build/corpo-debug.apk
"$GODOT" --headless --path . --export-debug "Touch test" build/corpo-touch-test.apk
"$GODOT" --headless --path . --export-debug "Draw test" build/corpo-draw-test.apk
"$GODOT" --headless --path . --export-debug "Gritty test" build/corpo-gritty-test.apk
test -s build/corpo-debug.apk && test -s build/corpo-touch-test.apk && test -s build/corpo-draw-test.apk
test -s build/corpo-gritty-test.apk
