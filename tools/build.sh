#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist
build=$(mktemp -d "$PWD/dist/build.XXXXXXXX")
godot --headless --path game --import
godot --headless --fixed-fps 60 --path game --script res://smoke.gd
godot --headless --path game --fixed-fps 60 --script res://route.gd
godot --headless --path game --fixed-fps 60 --script res://route.gd -- --shared
godot --headless --script tools/notices.gd > "$build/GODOT.txt"
grep -q 'Permission is hereby granted' "$build/GODOT.txt"
for os in Linux Windows macOS; do
  mkdir "$build/$os"
  cp LICENSE NOTICES.md "$build/GODOT.txt" START.txt "$build/$os/"
  case "$os" in
    Linux) file=Zaphods.x86_64 ;;
    Windows) file=Zaphods.exe ;;
    macOS) file=Zaphods.zip ;;
  esac
  godot --headless --path game --export-release "$os" "$build/$os/$file"
  if [[ $os == macOS ]]; then
    mv "$build/$os/$file" "$build/app.zip"
    unzip -q "$build/app.zip" -d "$build/$os"
  fi
  (cd "$build/$os" && zip -qry "$build/Zaphods-$os.zip" .)
done
mv "$build"/Zaphods-*.zip dist/
(cd dist && sha256sum Zaphods-*.zip > SHA256SUMS.txt)
