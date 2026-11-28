#!/usr/bin/env bash
# Runs a Godot command and also fails on script or engine errors in its output.
# Usage: ci/run_godot.sh <log name> <command...>
set -uo pipefail
mkdir -p build/logs
log="build/logs/$1.log"
shift
"$@" 2>&1 | tee "$log"
status=${PIPESTATUS[0]}
if grep -E "SCRIPT ERROR|Parse Error|^ERROR:" "$log" > /dev/null; then
  echo "::error::Errors found in $log"
  exit 1
fi
exit "$status"
