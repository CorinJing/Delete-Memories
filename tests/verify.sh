#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -z "${GODOT:-}" ]; then
    GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
    if [ ! -x "$GODOT" ]; then GODOT="$HOME/Downloads/Godot.app/Contents/MacOS/Godot"; fi
fi
"$GODOT" --headless --path . --import
out=$("$GODOT" --headless --path . --quit-after 900 -- --verify)
printf '%s\n' "$out"
grep -q 'VERIFY failures=0' <<< "$out"
