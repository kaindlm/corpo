#!/usr/bin/env bash
# Installs an app on a connected device or emulator, taps it and checks that it stays open.
# Usage: smoke_android.sh [apk] [package]
set -euo pipefail
cd "$(dirname "$0")/.."
apk="${1:-build/corpo-debug.apk}"
package="${2:-com.example.corpo}"
name="$(basename "$apk" .apk)"

# A freshly started emulator is busy for a while and closes apps on its own.
for _ in $(seq 40); do
  load="$(adb shell cut -d. -f1 /proc/loadavg | tr -d '\r')"
  (( load < 3 )) && break
  sleep 3
done
echo "Device load before launch: $load"

adb install -r "$apk"
adb shell settings put secure immersive_mode_confirmations confirmed
adb logcat -b all -c
adb shell am start -W -n "$package/com.godot.game.GodotAppLauncher"
sleep 25
adb shell input tap 540 1200
sleep 2
adb logcat -d > "build/$name-logcat.txt"
adb exec-out screencap -p > "build/$name-device.png"
if ! adb shell pidof "$package"; then
  echo "The game closed after opening. Activity events:"
  adb logcat -b events -d | grep -E "wm_|am_|configuration_changed" | cut -c1-300 | tail -40 || true
  echo "Log:"
  grep -iE "godot|FATAL|signal|config changes|lowmemory" "build/$name-logcat.txt" | cut -c1-300 | tail -60 || true
  exit 1
fi
if grep -E "SCRIPT ERROR|FATAL EXCEPTION" "build/$name-logcat.txt"; then
  exit 1
fi
echo "Installed, opened and still running"
