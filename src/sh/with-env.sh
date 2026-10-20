#!/usr/bin/env bash
# Explicit subprocess boundary: preserve inherited paths without Kame env grants.
set -euo pipefail
src=$(realpath -m -- "$1")
deps=$(realpath -m -- "$2")
run=$(realpath -m -- "$3")
shift 3
export PATH="$PWD/bin:$run/bin:$PATH"
export PYTHONPATH="$src/py${PYTHONPATH:+:$PYTHONPATH}"
export NODE_PATH="$src/js${NODE_PATH:+:$NODE_PATH}"
for dependency in "$deps"/*; do
  [[ ! -d "$dependency/bin" ]] || PATH="$dependency/bin:$PATH"
  [[ ! -d "$dependency/src/py" ]] || PYTHONPATH="$dependency/src/py:$PYTHONPATH"
  [[ ! -d "$dependency/src/js" ]] || NODE_PATH="$dependency/src/js:$NODE_PATH"
done
exec "$@"
