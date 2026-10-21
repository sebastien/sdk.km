#!/usr/bin/env bash
# Observe disk only: Kame metadata reads can demand registered producers.
set -euo pipefail
for path do
  if [[ -L "$path" ]]; then
    printf 'symlink %s\n' "$path"
  elif [[ -f "$path" ]]; then
    stat -c '%s %n' -- "$path"
  elif [[ -e "$path" ]]; then
    printf 'not-file %s\n' "$path"
  else
    printf 'missing %s\n' "$path"
  fi
done
