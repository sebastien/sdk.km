#!/usr/bin/env bash
# Print SDK source expressions, never evaluate secret-bearing project values.
set -euo pipefail
awk '
  /^[A-Z][A-Z0-9_]*[[:space:]]*(\?=|=)/ { definition=1; printf "%s:%d: %s\n", FILENAME, FNR, $0; next }
  definition && /^[[:space:]]+[^[:space:]]/ { printf "%s:%d: %s\n", FILENAME, FNR, $0; next }
  { definition=0 }
' "$@"
