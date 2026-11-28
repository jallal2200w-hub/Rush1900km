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

# The game logs where its buttons are; they must be on screen.
locate() {
	read -r X Y < <(grep -F "[CarRush] at $1 " "$OUT/logcat.txt" | tail -1 | sed -E "s/.*at $1 ([0-9-]+) ([0-9-]+).*/\1 \2/")
	grep -F "[CarRush] at $1 " "$OUT/logcat.txt" | tail -1
	[ "$X" -gt 0 ] && [ "$X" -lt "$WIDTH" ] && [ "$Y" -gt 0 ] && [ "$Y" -lt "$HEIGHT" ] || fail "button '$1' is off screen"
}

locate start
adb shell input tap "$X" "$Y"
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
