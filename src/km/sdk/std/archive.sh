#!/usr/bin/env bash
# Entry point for the acceptance oracle. Recipes call std-archive! directly.
set -euo pipefail
exec kame do run --lang kash "$(dirname -- "$0")/process.kash" -c '(std-archive! args.0 args.1 args.2 args.3 (slice 4 args))' -- "$@"
