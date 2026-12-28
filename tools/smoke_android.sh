#!/usr/bin/env bash
# Installs build/corpo-debug.apk on a connected device or emulator and checks that it stays open.
set -euo pipefail
cd "$(dirname "$0")/.."
package="com.example.corpo"

# Android changes its own settings for a while after starting up. Godot can't
# survive that and closes, so wait until nothing has changed for 30 seconds.
adb logcat -G 16M
previous=-1
quiet=0
for _ in $(seq 60); do
  changes="$(adb logcat -d | grep -c 'Config changes=' || true)"
  if [[ "$changes" == "$previous" ]]; then quiet=$((quiet + 1)); else quiet=0; fi
  previous="$changes"
  (( quiet >= 10 )) && break
  sleep 3
done
echo "Settled after $changes configuration changes"

adb install -r build/corpo-debug.apk
adb shell settings put secure immersive_mode_confirmations confirmed
adb logcat -b all -c
adb shell am start -W -n "$package/com.godot.game.GodotAppLauncher"
sleep 25
adb logcat -d > build/logcat.txt
adb exec-out screencap -p > build/device.png
if ! adb shell pidof "$package"; then
  echo "The game closed after opening. Activity events:"
  adb logcat -b events -d | grep -E "wm_|am_|configuration_changed" | cut -c1-300 | tail -40 || true
  echo "Log:"
  grep -iE "godot|FATAL|signal|config changes|lowmemory" build/logcat.txt | cut -c1-300 | tail -60 || true
  exit 1
fi
if grep -E "SCRIPT ERROR|FATAL EXCEPTION" build/logcat.txt; then
  exit 1
fi
echo "Installed, opened and still running"
