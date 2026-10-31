#!/usr/bin/env bash
# Tidy's status 1 is warnings, 2 is fatal. Never publish partial fatal output.
set -euo pipefail
output=$1
shift
bash "$(dirname -- "$0")/../std/prepare-output.sh" "$output"
temporary=$(mktemp -- "${output}.XXXXXX")
trap 'rm -f -- "$temporary"' EXIT
status=0
"$@" -o "$temporary" || status=$?
[[ $status -le 1 ]] || exit "$status"
[[ -s "$temporary" ]] || { printf 'Tidy produced no output\n' >&2; exit 1; }
mv -fT -- "$temporary" "$output"
