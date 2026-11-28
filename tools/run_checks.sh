#!/usr/bin/env bash
# Imports the project and runs the headless tests. Fails on any engine error.
# Usage: tools/run_checks.sh [godot binary]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${1:-godot}"
LOG="$(mktemp)"

# On a fresh checkout the first pass starts before the project font has been
# imported and reports it as missing, so only the second pass is checked.
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --import 2>&1 | tee "$LOG"
"$GODOT" --headless --fixed-fps 60 --path . res://tests/test_runner.tscn 2>&1 | tee -a "$LOG"

grep -q " 0 failed" "$LOG" || { echo "Tests did not finish successfully"; exit 1; }
# The test suite deliberately loads a missing map, which never prints an engine error.
if grep -E "SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR:|^USER ERROR:" "$LOG"; then
	echo "Engine errors found"
	exit 1
fi
