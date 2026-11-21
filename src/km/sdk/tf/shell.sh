#!/usr/bin/env bash
# Terminal handoff. A child is not process replacement.
set -euo pipefail
cd -- "$1"
shift
exec "$@"
