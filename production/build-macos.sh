#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -z "${GODOT:-}" ]; then
    GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
    if [ ! -x "$GODOT" ]; then GODOT="$HOME/Downloads/Godot.app/Contents/MacOS/Godot"; fi
fi
app="$PWD/build/人生删除事务所.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources" build/LastStop.iconset
touch build/.gdignore
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-pack macOS "$app/Resources/LastStop.pck"
"$GODOT" --headless --path . --script production/notices.gd
cp build/Godot-LICENSE.txt "$app/Resources/"
cp production/Info.plist "$app/"
cp "$GODOT" "$app/MacOS/Godot"
clang -arch arm64 -arch x86_64 -Os production/launcher.c -o "$app/MacOS/LastStop"
for n in 16 32 128 256 512; do
    sips -z "$n" "$n" art/icon.png --out "build/LastStop.iconset/icon_${n}x${n}.png" >/dev/null
    sips -z "$((n*2))" "$((n*2))" art/icon.png --out "build/LastStop.iconset/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns build/LastStop.iconset -o "$app/Resources/LastStop.icns"
codesign --force --sign - "$app/MacOS/Godot"
codesign --force --sign - "$app/.."
codesign --verify --deep "$app/.."
echo "$app/.."
