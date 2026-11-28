#!/usr/bin/env bash
# Checks the signature, package data, architectures and offline-only permissions.
set -euo pipefail
APK="$1"
TOOLS="$ANDROID_HOME/build-tools/35.0.1"
"$TOOLS/apksigner" verify --verbose "$APK"
"$TOOLS/aapt2" dump badging "$APK" | tee build/apk_badging.txt
unzip -l "$APK" | grep -E "lib/(arm64-v8a|armeabi-v7a)/libgodot_android.so"
test "$(unzip -l "$APK" | grep -c libgodot_android.so)" -eq 2
if grep -q "android.permission.INTERNET" build/apk_badging.txt; then
  echo "::error::The offline game must not request internet access"
  exit 1
fi
grep -q "package: name='ir.daneshyar.game'" build/apk_badging.txt
{
  echo "file=$(basename "$APK")"
  echo "bytes=$(stat -c %s "$APK")"
  echo "sha256=$(sha256sum "$APK" | cut -d' ' -f1)"
} | tee build/apk_info.txt
