#!/usr/bin/env bash
# Run after tools/build.sh. Exercise the exported game and render fresh review views.
set -euo pipefail
cd "$(dirname "$0")/.."
(cd dist && sha256sum -c SHA256SUMS.txt)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for platform in Linux Windows macOS; do
  unzip -q "dist/Zaphods-$platform.zip" -d "$tmp/$platform"
  grep -Fx "config/version=\"$(cat "$tmp/$platform/VERSION.txt")\"" game/project.godot
  for notice in GODOT.txt LICENSE NOTICES.md START.txt; do
    test -s "$tmp/$platform/$notice"
  done
done
test -s "$tmp/Windows/Zaphods.exe"
test -s "$tmp/Windows/Zaphods.pck"
mac="$tmp/macOS/Zaphods Revisited.app/Contents"
test -x "$mac/MacOS/Zaphods Revisited"
test -s "$mac/Resources/Zaphods Revisited.pck"
"$tmp/Linux/Zaphods.x86_64" --headless --quit-after 10 2>&1 | tee "$tmp/start.log"
if grep -E '(SCRIPT )?ERROR:' "$tmp/start.log"; then exit 1; fi

# The v2 renderer writes to ../screenshots. Keep the committed images untouched.
mkdir "$tmp/screenshots"
cp -R game "$tmp/game"
capture=(res://capture.gd -- --out "$tmp/screenshots")
if grep -q '^run/main_scene="res://main_v2.tscn"' game/project.godot; then
  capture=(res://capture_v2.gd)
fi
LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a godot --path "$tmp/game" --display-driver x11 \
  --audio-driver Dummy --rendering-driver opengl3 --script "${capture[@]}"
mkdir -p dist/views
for image in 03-bar-end 04-holodeck 05-reverse 11-barefax dance-floor; do
  test -s "$tmp/screenshots/$image.png"
  cp "$tmp/screenshots/$image.png" dist/views/
done
