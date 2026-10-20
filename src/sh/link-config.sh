#!/usr/bin/env bash
# Explicit execution only. Config links are not declared as managed file outputs.
set -euo pipefail

source=$(realpath -e -- "$1")
root=$(pwd -P)
target=$(realpath -ms -- "$2")
case "$target" in
  "$root"/*) ;;
  *) printf 'SDK config destination must be inside the project\n' >&2; exit 1 ;;
esac
parent=$(dirname -- "$target")
while [[ "$parent" != "$root" ]]; do
  if [[ -L "$parent" ]]; then
    printf 'SDK refuses a symlinked config parent: %s\n' "$parent" >&2
    exit 1
  fi
  parent=$(dirname -- "$parent")
done

if [[ -L "$target" ]]; then
  if [[ "$(realpath -m -- "$target")" != "$source" ]]; then
    printf 'SDK preserves a conflicting config link: %s\n' "$target" >&2
    exit 1
  fi
elif [[ -e "$target" ]]; then
  printf 'SDK preserves consumer-owned config: %s\n' "$target" >&2
else
  mkdir -p -- "$(dirname -- "$target")"
  ln -sT -- "$source" "$target"
fi
