#!/usr/bin/env bash
set -euo pipefail
checksums="$(dirname "$(realpath "$0")")/godot.sha512"
cd "${RUNNER_TEMP:?}"
for asset in Godot_v4.8-stable_linux.x86_64.zip Godot_v4.8-stable_export_templates.tpz; do
  curl -fsSL --retry 3 -o "$asset" "https://github.com/godotengine/godot/releases/download/4.8-stable/$asset"
done
sha512sum -c "$checksums"
mkdir -p bin
unzip -q Godot_v4.8-stable_linux.x86_64.zip
install -m755 Godot_v4.8-stable_linux.x86_64 bin/godot
echo "$PWD/bin" >> "$GITHUB_PATH"
templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.8.stable"
mkdir -p "$templates"
unzip -qj Godot_v4.8-stable_export_templates.tpz templates/{linux_release.x86_64,windows_release_x86_64.exe,macos.zip,web_nothreads_release.zip} -d "$templates"
