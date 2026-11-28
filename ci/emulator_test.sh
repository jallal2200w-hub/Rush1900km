#!/usr/bin/env bash
# Installs the APK on a headless Android 9 emulator, starts a drive and takes screenshots.
set -euo pipefail
APK="$1"
GPU="${2:-swangle_indirect}"  # emulated graphics backend
OUT="build/emulator/$GPU"
PACKAGE=ir.daneshyar.game
IMAGE="system-images;android-28;default;x86_64"
SDK="$ANDROID_HOME/cmdline-tools/latest/bin"
ADB="$ANDROID_HOME/platform-tools/adb"
mkdir -p "$OUT"

echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm.rules >/dev/null
sudo udevadm control --reload-rules && sudo udevadm trigger --name-match=kvm

"$SDK/sdkmanager" "emulator" "$IMAGE" >/dev/null
export ANDROID_AVD_HOME="$HOME/.android/avd"
mkdir -p "$ANDROID_AVD_HOME"
echo no | "$SDK/avdmanager" create avd -n test -k "$IMAGE" --force >/dev/null
cat >> "$ANDROID_AVD_HOME/test.avd/config.ini" <<'INI'
hw.lcd.width=720
hw.lcd.height=1280
hw.lcd.density=320
hw.ramSize=4096
disk.dataPartition.size=2G
INI
"$ANDROID_HOME/emulator/emulator" -avd test -no-window -no-audio -no-boot-anim -no-snapshot \
  -partition-size 2048 -gpu "$GPU" > "$OUT/emulator.log" 2>&1 &
EMULATOR=$!
trap 'timeout 30 "$ADB" logcat -d > "$OUT/logcat.txt" 2>/dev/null || true; kill $EMULATOR 2>/dev/null || true; sleep 15' EXIT

sleep 20
if ! kill -0 $EMULATOR 2>/dev/null; then
  echo "::error::The emulator did not start"
  tail -5 "$OUT/emulator.log"
  exit 1
fi
timeout 400 "$ADB" wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 3; done'
sleep 20
"$ADB" shell settings put secure immersive_mode_confirmations confirmed
"$ADB" install "$APK"
"$ADB" logcat -c
"$ADB" shell monkey -p $PACKAGE -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 35
"$ADB" exec-out screencap -p > "$OUT/1_menu.png"
# Landscape 1280x720 matches the game's base layout: start button, then hold gas.
"$ADB" shell input tap 640 330
sleep 25
"$ADB" exec-out screencap -p > "$OUT/2_drive.png"
"$ADB" shell input swipe 1181 586 1181 586 15000 &
HOLD=$!
sleep 11
"$ADB" exec-out screencap -p > "$OUT/3_gas.png"
wait $HOLD
"$ADB" shell pidof $PACKAGE | tee "$OUT/pid.txt"
"$ADB" logcat -d > "$OUT/logcat.txt"
if grep -m 10 -E "FATAL EXCEPTION|SCRIPT ERROR|Fatal signal|Program linking failed|shader failed to compile" "$OUT/logcat.txt"; then
  echo "::error::The game reported a crash, script error or shader error on the emulator"
  exit 1
fi
test -s "$OUT/pid.txt"
