#!/usr/bin/env bash
# Entry point for the acceptance oracle and remaining Bash callers.
set -euo pipefail
exec kame do run --lang kash "$(dirname -- "$0")/process.kash" -c '(std-link-config! args.0 args.1)' -- "$@"
