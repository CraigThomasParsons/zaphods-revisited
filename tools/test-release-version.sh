#!/usr/bin/env bash
set -euo pipefail
script="$(realpath "$(dirname "$0")/release-version.sh")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q -b main
git config user.name Test
git config user.email test@example.invalid
git config commit.gpgsign false
git config tag.gpgsign false
mkdir game
commit() { git commit -qm "${1:-test}" --allow-empty; }
expect() {
  printf 'config/version="%s"\n' "$1" > game/project.godot
  result=$("$script")
  [[ "$result" == "$(printf 'version=%s\npublish=%s' "$2" "$3")" ]]
  grep -Fxq "config/version=\"$2\"" game/project.godot
  echo "PASS $result"
}
commit
expect 0.1.0 0.1.0 true
git tag v0.1.0
commit
expect 0.2.0 0.2.0 true
git tag -a v0.2.0 -m published
expect 0.2.0 0.2.0 false
commit
git tag v2.0.0-preview
expect 0.2.0 0.2.1 true
git tag v0.2.9
commit
expect 0.2.0 0.2.10 true
git tag v0.2.10
commit
expect 0.2.0 0.2.11 true
expect 1.0.0 1.0.0 true
git checkout -q --detach HEAD~2
expect 0.2.0 0.2.0 false
commit divergent
expect 0.2.0 0.2.0 false
echo 'config/version="invalid"' > game/project.godot
if "$script"; then exit 1; fi
echo 'PASS malformed version rejected'
