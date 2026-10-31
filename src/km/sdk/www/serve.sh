#!/usr/bin/env bash
# Resolve import paths before changing directories; the user starts services.
set -euo pipefail
src=$1 deps=$2 run=$3 directory=$4 python=$5 module=$6 port=$7
helper=$(dirname -- "$(realpath -- "$0")")/../std/with-env.sh
command=("$python" -m "$module")
if [[ "$module" == extra ]]; then export PORT=$port; else command+=("$port"); fi
if [[ -n "$directory" ]]; then
  # with-env computes project-relative paths before the cwd changes.
  exec bash "$helper" "$src" "$deps" "$run" bash -c 'cd -- "$1"; shift; exec "$@"' sdk-server "$directory" "${command[@]}"
fi
exec bash "$helper" "$src" "$deps" "$run" "${command[@]}"
