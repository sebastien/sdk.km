#!/usr/bin/env bash
# Process entry point for Bash helpers sharing the Kash output guard.
set -euo pipefail
exec kame do run --lang kash "$(dirname -- "$0")/output.kash" -c '(std-prepare-output! args.0)' -- "$@"
