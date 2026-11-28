#!/usr/bin/env bash
# Downloads the pinned Godot editor and export templates and verifies their checksums.
set -euo pipefail
VERSION="${GODOT_VERSION:?}"
DIR="${GODOT_DIR:?}"
BASE="https://github.com/godotengine/godot/releases/download/${VERSION}-stable"
EDITOR="Godot_v${VERSION}-stable_linux.x86_64.zip"
TEMPLATES="Godot_v${VERSION}-stable_export_templates.tpz"

mkdir -p "$DIR" && cd "$DIR"
curl -fsSL --retry 3 -o SHA512-SUMS.txt "$BASE/SHA512-SUMS.txt"
for file in "$EDITOR" "$TEMPLATES"; do
  [ -f "$file" ] || curl -fsSL --retry 3 -o "$file" "$BASE/$file"
  grep " ${file}\$" SHA512-SUMS.txt | sha512sum --check -
done
unzip -oq "$EDITOR"
mv -f "Godot_v${VERSION}-stable_linux.x86_64" godot
TARGET="$HOME/.local/share/godot/export_templates/${VERSION}.stable"
mkdir -p "$TARGET"
unzip -oqj "$TEMPLATES" 'templates/android_release.apk' 'templates/android_debug.apk' 'templates/version.txt' -d "$TARGET"
