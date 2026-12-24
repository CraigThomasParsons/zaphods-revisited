#!/usr/bin/env bash
# Run after Godot has imported game/. Keep the Pages artifact free of other builds.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist
tmp=$(mktemp -d "$PWD/dist/web-build.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/web" "$tmp/screenshots"
godot --headless --path game --export-release Web "$tmp/web/index.html"
cp web/club.{css,js} LICENSE NOTICES.md "$tmp/web/"
godot --headless --script tools/notices.gd > "$tmp/web/GODOT.txt"
sed -n 's/^config\/version="\(.*\)"$/\1/p' game/project.godot > "$tmp/web/VERSION.txt"
cp -R game "$tmp/game"
LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a godot --path "$tmp/game" --display-driver x11 \
  --audio-driver Dummy --rendering-driver opengl3 --script res://capture_v2.gd -- --gallery
cp "$tmp/screenshots/"*.webp "$tmp/web/"
(
  cd "$tmp/web"
  for file in index.{html,js,wasm,pck} club.{css,js} {dance_floor,bar_end,holodeck,bar_to_floor,barefax}.webp VERSION.txt; do
    test -s "$file"
  done
  grep -q 'window.clubConfig = {' index.html
  grep -q 'Permission is hereby granted' GODOT.txt
  zip -q "$tmp/Zaphods-Web.zip" ./*
)
if [[ -e dist/web ]]; then mv dist/web "$tmp/previous"; fi
mv "$tmp/web" dist/web
mv "$tmp/Zaphods-Web.zip" dist/
(cd dist && sha256sum Zaphods-*.zip > SHA256SUMS.txt && sha256sum -c SHA256SUMS.txt)
