#!/bin/bash
# Exercise the built app with its own temporary bundle ID, including a crash.
set -euo pipefail
dir=$(mktemp -d)
app="$dir/Scapes.app"
id="local.scapes.instance.$(uuidgen)"
ditto .build/Scapes.app "$app"
plutil -replace CFBundleIdentifier -string "$id" "$app/Contents/Info.plist"
plutil -replace SUEnableAutomaticChecks -bool false "$app/Contents/Info.plist"
codesign --force --sign - "$app"
exe="$app/Contents/MacOS/Scapes"
pids=()
cleanup() {
    for pid in "${pids[@]}"; do
        if [[ "$(ps -p "$pid" -o command=)" == "$exe" ]]; then kill "$pid"; fi
    done
    python3 - "$dir" "$id" <<'PY'
from pathlib import Path
import shutil, sys
shutil.rmtree(sys.argv[1])
lock = Path.home() / 'Library/Application Support' / sys.argv[2] / 'instance.lock'
if lock.exists():
    lock.unlink()
    lock.parent.rmdir()
PY
}
trap cleanup EXIT
for i in {1..5}; do
    "$exe" &
    pids+=("$!")
done
sleep 4
running=()
for pid in "${pids[@]}"; do
    if kill -0 "$pid" 2>/dev/null; then running+=("$pid"); fi
done
test "${#running[@]}" = 1
echo "Concurrent launches left one process."
"$exe" &
second=$!
pids+=("$second")
sleep 1
if kill -0 "$second" 2>/dev/null; then exit 1; fi
kill -KILL "${running[0]}"
wait "${running[0]}" 2>/dev/null || true
"$exe" &
pid=$!
pids+=("$pid")
sleep 2
kill -0 "$pid"
echo "Relaunch after abrupt termination passed."
