#!/usr/bin/env bash
# Builds build/CarRushSedan.apk with the plain Android SDK tools (no Gradle).
set -euo pipefail
cd "$(dirname "$0")/.."
tools="$ANDROID_HOME/build-tools/${BUILD_TOOLS}"
jar="$ANDROID_HOME/platforms/android-${PLATFORM}/android.jar"
rm -rf build && mkdir -p build/classes build/dex
"$tools/aapt2" compile --dir android/res -o build/res.zip
"$tools/aapt2" link -I "$jar" --manifest android/AndroidManifest.xml -A android/assets \
  --min-sdk-version 24 --target-sdk-version "$PLATFORM" \
  --version-code "${VERSION_CODE:-1}" --version-name "1.${VERSION_CODE:-1}" \
  -o build/unsigned.apk build/res.zip
javac -nowarn -source 11 -target 11 -classpath "$jar" -d build/classes $(find android/src -name '*.java')
"$tools/d8" --min-api 24 --lib "$jar" --output build/dex $(find build/classes -name '*.class')
(cd build/dex && zip -q ../unsigned.apk classes.dex)
"$tools/zipalign" -f 4 build/unsigned.apk build/aligned.apk
"$tools/apksigner" sign --ks "$KEYSTORE" --ks-pass pass:android --ks-key-alias androiddebugkey \
  --out build/CarRushSedan.apk build/aligned.apk
"$tools/apksigner" verify --print-certs build/CarRushSedan.apk
