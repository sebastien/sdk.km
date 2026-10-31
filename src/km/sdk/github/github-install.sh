#!/usr/bin/env bash
# Missing-only provisioning. Existing checkouts are validated, never switched.
set -euo pipefail
deps=$1 run=$2 base=$3 spec=$4
[[ "$spec" =~ ^([A-Za-z0-9][A-Za-z0-9_.-]*)/([A-Za-z0-9][A-Za-z0-9_.-]*)(@(.+))?$ ]] || { printf 'Expected owner/repo[@revision]\n' >&2; exit 1; }
owner=${BASH_REMATCH[1]} repo=${BASH_REMATCH[2]} revision=${BASH_REMATCH[4]:-}
[[ "$revision" != -* && "$revision" != *$'\n'* ]] || { printf 'Invalid repository revision\n' >&2; exit 1; }
destination=$deps/$repo
remote=${base%/}/$owner/$repo.git
project=$(pwd -P)
lexical=$(realpath -ms -- "$destination")
case "$lexical" in "$project"/*) ;; *) printf 'Dependency destination must be inside project\n' >&2; exit 1 ;; esac
parent=$(dirname -- "$lexical")
while [[ "$parent" != "$project" ]]; do
  [[ ! -L "$parent" ]] || { printf 'Refusing symlinked dependency parent\n' >&2; exit 1; }
  parent=$(dirname -- "$parent")
done
if [[ -e "$destination" || -L "$destination" ]]; then
  [[ -d "$destination" ]] || { printf 'Dependency destination is not a directory\n' >&2; exit 1; }
  checkout=$(git -C "$destination" rev-parse --show-toplevel)
  [[ $(realpath -e -- "$checkout") == "$(realpath -e -- "$destination")" ]] || { printf 'Dependency destination is not a repository root: %s\n' "$destination" >&2; exit 1; }
  actual=$(git -C "$destination" remote get-url origin)
  if [[ "$actual" != "$remote" ]]; then
    [[ "$base" == https://github.com && ( "$actual" == "git@github.com:$owner/$repo.git" || "$actual" == "https://github.com/$owner/$repo" || "$actual" == "ssh://git@github.com/$owner/$repo.git" ) ]] || { printf 'Conflicting repository at %s\n' "$destination" >&2; exit 1; }
  fi
  if [[ -n "$revision" ]]; then
    expected=$(git -C "$destination" rev-parse --verify --end-of-options "$revision^{commit}")
    current=$(git -C "$destination" rev-parse HEAD)
    [[ "$expected" == "$current" ]] || { printf 'Preserving checkout at %s; select revision %s manually\n' "$destination" "$revision" >&2; exit 1; }
  fi
else
  mkdir -p -- "$deps"
  temporary=$(mktemp -d -- "$deps/.sdk-clone.XXXXXX")
  trap 'rm -rf -- "$temporary"' EXIT
  git clone --no-checkout -- "$remote" "$temporary"
  git -C "$temporary" checkout --detach "${revision:-HEAD}"
  mv -T -n -- "$temporary" "$destination"
  [[ ! -d "$temporary" ]] || { printf 'Dependency destination appeared during clone; preserving it\n' >&2; exit 1; }
fi
helper=$(dirname -- "$0")/../std/link-config.sh
[[ ! -e "$destination/bin/$repo" ]] || bash "$helper" "$destination/bin/$repo" "$run/bin/$repo"
[[ ! -d "$destination/src/py/$repo" ]] || bash "$helper" "$destination/src/py/$repo" "$run/lib/py/$repo"
