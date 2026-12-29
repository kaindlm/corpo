#!/usr/bin/env bash
# Renders every screen listed in tools/screenshot.gd to build/screens/. Needs xvfb.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
mkdir -p build && touch build/.gdignore
rm -rf build/screens && mkdir build/screens
"$GODOT" --headless --path . --import > build/import.log 2>&1 || { cat build/import.log; exit 1; }
# Three at a time is faster. Without a time limit, a script error would leave Godot open for ever.
for part in 1 2 3; do
  # Each part needs its own data folder, or they read each other's half-written shader cache.
  mkdir -p "build/data-$part"
  XDG_DATA_HOME="$ROOT/build/data-$part" timeout 360 xvfb-run -a -s "-screen 0 1560x720x24" "$GODOT" --path . --audio-driver Dummy \
    --rendering-method gl_compatibility --resolution 1560x720 --fixed-fps 60 \
    -s res://tools/screenshot.gd -- "$part/3" > "build/screens-$part.log" 2>&1 &
  parts[part]=$!
done
failed=0
for part in 1 2 3; do wait "${parts[part]}" || failed=1; done
cat build/screens-*.log | tee build/screens.log
if ((failed)); then
  echo "Godot stopped before it finished"
  exit 1
fi
if grep -qE "SCRIPT ERROR|Parse Error|Failed to load" build/screens.log; then
  echo "Godot reported errors"
  exit 1
fi
