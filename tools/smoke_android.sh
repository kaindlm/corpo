#!/usr/bin/env bash
# Installs build/corpo-debug.apk on a connected device or emulator and checks that it stays open.
set -euo pipefail
cd "$(dirname "$0")/.."
package="com.example.corpo"

adb install -r build/corpo-debug.apk
adb logcat -b all -c
adb shell monkey -p "$package" -c android.intent.category.LAUNCHER 1 > /dev/null
sleep 25
adb logcat -d > build/logcat.txt
adb exec-out screencap -p > build/device.png
if ! adb shell pidof "$package"; then
  echo "The game closed after opening"
  echo "Activity events:"
  adb logcat -b events -d | grep -E "wm_|am_|configuration_changed" | grep -E "corpo|configuration" | tail -40
  echo "Log:"
  grep -iE "godot|FATAL|signal|config changes|lowmemory" build/logcat.txt | cut -c1-300 | tail -60
  exit 1
fi
if grep -E "SCRIPT ERROR|FATAL EXCEPTION" build/logcat.txt; then
  exit 1
fi
echo "Installed, opened and still running"
