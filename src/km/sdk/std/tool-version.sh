#!/usr/bin/env bash
set -euo pipefail
output=$1
shift
[[ $# -gt 0 ]]
bash "$(dirname -- "$0")/prepare-output.sh" "$output"
temporary=$(mktemp -- "${output}.XXXXXX")
trap 'rm -f -- "$temporary"' EXIT
"$@" > "$temporary"
[[ -s "$temporary" ]] || { printf 'Version command produced no output\n' >&2; exit 1; }
if [[ -f "$output" ]] && cmp -s -- "$temporary" "$output"; then exit 0; fi
mv -fT -- "$temporary" "$output"
