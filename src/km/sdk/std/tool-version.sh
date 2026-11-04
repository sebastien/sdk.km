#!/usr/bin/env bash
# Entry point for the acceptance oracle. Recipes call std-tool-version! directly.
set -euo pipefail
exec kame do run --lang kash "$(dirname -- "$0")/process.kash" -c '(std-tool-version! args.0 (slice 1 args))' -- "$@"
