#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../dist"
target=${1:?Pass the itch.io account/project-slug}
version=${2:?Pass the release version}
[[ "$target" =~ ^[a-zA-Z0-9_-]+/[a-zA-Z0-9_-]+$ ]] || exit 2
sha256sum -c SHA256SUMS.txt
for pair in Windows:windows macOS:osx Linux:linux; do
  "${BUTLER:-butler}" push "Zaphods-${pair%:*}.zip" "$target:${pair#*:}" --userversion "$version"
done
# Older releases only have desktop files.
if grep -Fq '  Zaphods-Web.zip' SHA256SUMS.txt; then
  "${BUTLER:-butler}" push Zaphods-Web.zip "$target:html5" --userversion "$version"
fi
