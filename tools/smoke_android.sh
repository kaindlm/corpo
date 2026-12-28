#!/usr/bin/env bash
# Installs build/corpo-debug.apk on a connected device or emulator and checks that it stays open.
set -euo pipefail
cd "$(dirname "$0")/.."
package="com.example.corpo"

adb install -r build/corpo-debug.apk
adb logcat -c
adb shell monkey -p "$package" -c android.intent.category.LAUNCHER 1 > /dev/null
sleep 25
adb logcat -d > build/logcat.txt
adb exec-out screencap -p > build/device.png
if ! adb shell pidof "$package"; then
  echo "The game closed after opening"
  grep -iE "godot|AndroidRuntime|FATAL" build/logcat.txt | tail -60
  exit 1
fi
if grep -E "SCRIPT ERROR|FATAL EXCEPTION" build/logcat.txt; then
  exit 1
fi
echo "Installed, opened and still running"
