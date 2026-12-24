#!/usr/bin/env bash
# Run in a full checkout. Stamp only the disposable build copy.
set -euo pipefail
project=game/project.godot
version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' "$project")
pattern='^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$'
[[ $version =~ $pattern ]] || { echo "Invalid project version: $version" >&2; exit 1; }
[[ $(git rev-parse --is-shallow-repository) == false ]] || exit 1

# Ignore prereleases and unrelated tag names.
tags=$(git tag --sort=-version:refname --list 'v*')
publish=true
while read -r tag; do
  [[ ${tag#v} =~ $pattern ]] || continue
  if git merge-base --is-ancestor HEAD "$tag"; then
    # Rerunning this release or an older run must never roll back either store.
    publish=false
    if [[ $(git rev-parse "$tag^{commit}") == "$(git rev-parse HEAD)" ]]; then
      version=${tag#v}
    fi
  elif ! git merge-base --is-ancestor "$tag" HEAD; then
    echo "Latest stable tag $tag has diverged from this commit. Build only." >&2
    publish=false
  elif [[ $(printf '%s\n' "v$version" "$tag" | sort -V | tail -1) == "$tag" ]]; then
    patch=${tag##*.}
    version="${tag%.*}.$((patch + 1))"
    version=${version#v}
  fi
  break
done <<< "$tags"
sed -i "s/^config\/version=.*/config\/version=\"$version\"/" "$project"
printf 'version=%s\npublish=%s\n' "$version" "$publish"
