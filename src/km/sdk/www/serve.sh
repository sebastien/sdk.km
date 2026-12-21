#!/usr/bin/env bash
# www-serve asks std/env.sh to resolve project import paths before changing cwd.
# An empty directory selects the project root; an invalid directory stops startup.
set -euo pipefail
src=$1 deps=$2 run=$3 directory=$4 python=$5 module=$6 port=$7
helper=$(dirname -- "$(realpath -- "$0")")/../std/env.sh
command=("$python" -m "$module")
if [[ "$module" == extra ]]; then export PORT=$port; else command+=("$port"); fi
if [[ -n "$directory" ]]; then
  # Resolve project paths first. Never serve the caller's cwd on a failed cd.
  exec bash "$helper" "$src" "$deps" "$run" bash -c 'CDPATH= cd -- "$1" || exit 1; shift; exec "$@"' sdk-server "$directory" "${command[@]}"
fi
exec bash "$helper" "$src" "$deps" "$run" "${command[@]}"
