#!/usr/bin/env bash
# Installs the APK on a running emulator, drives through the touch UI and fails on
# crashes or Godot errors. Usage: tools/emulator_smoke.sh <apk>
set -euo pipefail

APK="$1"
PACKAGE="io.github.jallal2200w.carrush1900km"
OUT="build/emulator"
mkdir -p "$OUT"

dump_log() { adb logcat -d > "$OUT/logcat.txt"; }
shot() { adb exec-out screencap -p > "$OUT/$1.png"; }
check_frame() {
	adb exec-out screencap > "$OUT/frame.raw"
	python3 tools/check_frame.py "$OUT/frame.raw" || fail "$1 is not rendered correctly"
	rm "$OUT/frame.raw"
}

fail() {
	echo "FAIL: $1"
	dump_log
	shot failure || true
	grep -E "godot|Godot|FATAL|AndroidRuntime" "$OUT/logcat.txt" | tail -80 || true
	exit 1
}

wait_for() {
	for _ in $(seq 1 90); do
		dump_log
		if grep -qF "$1" "$OUT/logcat.txt"; then
			echo "ok: $1"
			return 0
		fi
		sleep 2
	done
	fail "timed out waiting for '$1'"
}

# Pixel Launcher can show a system ANR dialog while the 3D scene is loading.
# It covers the game UI, so dismiss it with Wait before sending game touches.
dismiss_launcher_anr() {
	for _ in $(seq 1 3); do
		adb shell uiautomator dump /sdcard/window.xml >/dev/null 2>&1 || true
		if adb shell cat /sdcard/window.xml 2>/dev/null | grep -q "Pixel Launcher isn't responding"; then
			echo "Pixel Launcher ANR dialog detected; selecting Wait"
			adb shell input tap "$((WIDTH * 44 / 100))" "$((HEIGHT * 48 / 100))"
			sleep 5
		else
			return 0
		fi
	done
	adb shell uiautomator dump /sdcard/window.xml >/dev/null 2>&1 || true
	if adb shell cat /sdcard/window.xml 2>/dev/null | grep -q "Pixel Launcher isn't responding"; then
		fail "Pixel Launcher ANR dialog did not dismiss"
	fi
}

# A freshly booted emulator is still applying system overlays, which recreates
# whatever activity is on screen. Let it settle before launching the game.
adb shell am wait-for-broadcast-idle > /dev/null
sleep 45

adb shell settings put secure immersive_mode_confirmations confirmed
adb install "$APK"
adb logcat -G 16M
adb logcat -c
adb shell monkey -p "$PACKAGE" -c android.intent.category.LAUNCHER 1 > /dev/null
wait_for "[CarRush] main menu ready"
sleep 12
shot 1_menu
check_frame "main menu"

# Screen size as the (landscape) app sees it.
read -r WIDTH HEIGHT < <(python3 -c 'import struct,sys; d=open(sys.argv[1],"rb").read(24); print(*struct.unpack(">II", d[16:24]))' "$OUT/1_menu.png")
echo "screen ${WIDTH}x${HEIGHT}"
[ "$WIDTH" -gt "$HEIGHT" ] || fail "the game is not in landscape"

dismiss_launcher_anr
shot 1_menu_ready
check_frame "main menu after system dialog handling"

# The game logs where its buttons are; they must be on screen.
locate() {
	read -r X Y < <(grep -F "[CarRush] at $1 " "$OUT/logcat.txt" | tail -1 | sed -E "s/.*at $1 ([0-9-]+) ([0-9-]+).*/\1 \2/")
	grep -F "[CarRush] at $1 " "$OUT/logcat.txt" | tail -1
	[ "$X" -gt 0 ] && [ "$X" -lt "$WIDTH" ] && [ "$Y" -gt 0 ] && [ "$Y" -lt "$HEIGHT" ] || fail "button '$1' is off screen"
}

locate start
# Godot reports button positions in physical window pixels. Some emulator
# images expose touch input in viewport coordinates instead, so try both.
wait_for_quick() {
	for _ in $(seq 1 25); do
		dump_log
		if grep -qF "$1" "$OUT/logcat.txt"; then
			echo "ok: $1"
			return 0
		fi
		sleep 1
	done
	return 1
}
adb shell input tap "$X" "$Y"
if ! wait_for_quick "[CarRush] game ready"; then
	dismiss_launcher_anr
	LAYOUT=$(grep -F "[CarRush] at start " "$OUT/logcat.txt" | tail -1)
	read -r WINDOW_W WINDOW_H VIEW_W VIEW_H < <(python3 -c 'import re,sys; m=re.search(r"window \(([0-9]+), ([0-9]+)\), view \(([0-9.]+), ([0-9.]+)\)", sys.argv[1]); print(*(m.groups() if m else ["","","",""]))' "$LAYOUT")
	if [ -n "${VIEW_W:-}" ] && [ -n "${WINDOW_W:-}" ]; then
		TX=$(python3 -c 'import sys; print(round(int(sys.argv[1]) * float(sys.argv[3]) / int(sys.argv[2])))' "$X" "$WINDOW_W" "$VIEW_W")
		TY=$(python3 -c 'import sys; print(round(int(sys.argv[1]) * float(sys.argv[3]) / int(sys.argv[2])))' "$Y" "$WINDOW_H" "$VIEW_H")
		echo "Retrying start button in viewport coordinates: $TX $TY"
		adb shell input tap "$TX" "$TY"
	fi
fi
wait_for "[CarRush] game ready"
sleep 12
shot 2_game
check_frame "game"

# Hold the gas button.
locate gas
adb shell input swipe "$X" "$Y" "$X" "$Y" 15000 &
HOLD=$!
sleep 11
shot 3_driving
wait "$HOLD"
wait_for "[CarRush] car is moving"

# Android back pauses.
adb shell input keyevent 4
wait_for "[CarRush] paused"
sleep 4
shot 4_paused

adb shell pidof "$PACKAGE" > /dev/null || fail "the app is no longer running"
dump_log
if grep -E "SCRIPT ERROR|SHADER ERROR|USER ERROR|godot +: +ERROR|Fatal signal|FATAL EXCEPTION" "$OUT/logcat.txt"; then
	fail "errors found in logcat"
fi
echo "Android smoke test passed"
