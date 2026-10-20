#!/usr/bin/env bash
# Refuse symlinked parents before a producer writes, without touching user files.
set -euo pipefail
[[ "/$1/" != *'/../'* ]] || { printf 'SDK output must not contain parent traversal\n' >&2; exit 1; }
root=$(pwd -P)
target=$(realpath -ms -- "$1")
case "$target" in "$root"/*) ;; *) printf 'SDK output must be inside the project\n' >&2; exit 1 ;; esac
parent=$(dirname -- "$target")
while [[ "$parent" != "$root" ]]; do
  [[ ! -L "$parent" ]] || { printf 'SDK refuses a symlinked output parent: %s\n' "$parent" >&2; exit 1; }
  parent=$(dirname -- "$parent")
done
[[ ! -L "$target" && ! -d "$target" ]] || { printf 'SDK output conflicts with a link or directory: %s\n' "$target" >&2; exit 1; }
mkdir -p -- "$(dirname -- "$target")"
