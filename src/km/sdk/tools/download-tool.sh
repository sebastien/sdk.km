#!/usr/bin/env bash
# Pins identify content, not integrity. Never replace a good binary with a partial download.
set -euo pipefail
output=$1 url=$2
bash "$(dirname -- "$0")/../std/prepare-output.sh" "$output"
temporary=$(mktemp -- "${output}.XXXXXX")
trap 'rm -f -- "$temporary"' EXIT
curl -fsSL -o "$temporary" -- "$url"
chmod +x "$temporary"
mv -fT -- "$temporary" "$output"
