#!/usr/bin/env bash
# Install on an emulator, wait for the first frame, tap start, wait for driving.
set -euo pipefail
pkg=io.github.jallal2200w.carrush1900web
mkdir -p build/emulator
dump() { adb logcat -d > build/emulator/logcat.txt; grep -E "CarRush|AndroidRuntime|chromium|cr_|RenderProcess|ANR in|lowmemory" build/emulator/logcat.txt | tail -60 || true; }
trap 'adb exec-out screencap -p > build/emulator/last.png || true; dump' EXIT
waitlog() { for _ in $(seq 90); do adb logcat -d -s CarRush:I | grep -q "$1" && return 0; sleep 2; done; echo "::error::$1 not logged"; return 1; }
adb install -r build/CarRushSedan.apk
adb shell settings put secure immersive_mode_confirmations confirmed
adb logcat -c
adb shell am start -W -n "$pkg/.MainActivity"
waitlog CR_READY
sleep 5
read -r x y < <(adb logcat -d -s CarRush:I | grep -o 'CR_READY [0-9]* [0-9]*' | tail -1 | awk '{print $2, $3}')
adb exec-out screencap -p > build/emulator/1_menu.png
read -r cx cy < <(adb logcat -d -s CarRush:I | grep -o 'cam [0-9]* [0-9]*' | tail -1 | awk '{print $2, $3}')
waitlog VIEW_ORIGIN
read -r ox oy < <(adb logcat -d -s CarRush:I | grep -o 'VIEW_ORIGIN [0-9]* [0-9]*' | tail -1 | awk '{print $2, $3}')
adb shell input tap "$((x + ox))" "$((y + oy))"
waitlog CR_DRIVE
sleep 3
adb exec-out screencap -p > build/emulator/2_drive.png
adb shell input tap "$((cx + ox))" "$((cy + oy))"
waitlog 'CR_CAM in'
sleep 3
adb exec-out screencap -p > build/emulator/3_cockpit.png
sleep 8
adb shell pidof "$pkg"
echo "::notice::Frame rate on the software-rendered emulator: $(adb logcat -d -s CarRush:I | grep -o 'CR_FPS [0-9.]* quality [0-9]' | tail -3 | tr '\n' ';')"
if adb logcat -d -s CarRush:I | grep -E "CR_ERROR|Uncaught"; then echo "::error::JavaScript error"; exit 1; fi
echo "::notice::Smoke test passed: app started, first frame drawn, start tapped, driving state reached, inside camera switched on."
